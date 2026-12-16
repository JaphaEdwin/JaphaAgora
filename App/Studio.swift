import SwiftUI
import AVFoundation
import Speech
import Translation

struct Review: Codable {
    var interval = 0
    var due = Date.distantPast
    var repetitions = 0
}
struct Attempt: Identifiable, Codable {
    var id = UUID()
    var date = Date()
    var lessonID: String
    var language: Language
    var audio: String?
    var seconds: Double
    var response = ""
    var translation = ""
    var reflection = ""
    var completed = false
}
struct ProgressData: Codable {
    var attempts: [Attempt] = []
    var reviews: [String: Review] = [:]
}
@MainActor final class Studio: NSObject, ObservableObject, AVAudioRecorderDelegate {
    @Published private(set) var data = ProgressData()
    @Published private(set) var importedLessons:[Lesson]=[]
    @Published private(set) var immersion:[ImmersionItem]=[]
    var allLessons:[Lesson] { curriculum + academyLessons + deepLessons + advancedLessons + importedLessons }
    @Published var notice = ""
    @Published private(set) var recording = false
    @Published private(set) var processing = false
    @Published private(set) var elapsed = 0.0
    @Published private(set) var level: Float = 0
    @Published private(set) var healthy = true
    @Published var current: UUID?
    private let fm = FileManager.default
    private var folder: URL { fm.urls(for: .documentDirectory, in: .userDomainMask)[0] }
    private var index: URL { folder.appendingPathComponent("agora.json") }
    private var backup: URL { folder.appendingPathComponent("agora-backup.json") }
    private var recorder: AVAudioRecorder?
    private var player: AVAudioPlayer?
    private let speaker = AVSpeechSynthesizer()
    private var timer: Timer?
    private var recognition: SFSpeechRecognitionTask?
    private var timeout: Task<Void,Never>?
    private var generation = UUID()
    private var observers: [NSObjectProtocol] = []
    override init() {
        super.init()
        importedLessons=(try? JSONDecoder().decode([Lesson].self,from:Data(contentsOf:folder.appendingPathComponent("packs.json")))) ?? []
        immersion=(try? JSONDecoder().decode([ImmersionItem].self,from:Data(contentsOf:folder.appendingPathComponent("immersion.json")))) ?? []
        if let d = try? Data(contentsOf:index), let v = try? JSONDecoder().decode(ProgressData.self,from:d) { data = v }
        else if let d = try? Data(contentsOf:backup), let v = try? JSONDecoder().decode(ProgressData.self,from:d) { data = v; notice = "Recovered previous library backup." }
        else if fm.fileExists(atPath:index.path) || fm.fileExists(atPath:backup.path) { healthy = false; notice = "Practice index unreadable. Export recordings in Files; writes are disabled." }
        let known = Set(data.attempts.compactMap(\.audio))
        for u in (try? fm.contentsOfDirectory(at:folder,includingPropertiesForKeys:nil)) ?? [] where u.pathExtension == "m4a" && !known.contains(u.lastPathComponent) {
            data.attempts.insert(Attempt(lessonID:"recovered",language:.french,audio:u.lastPathComponent,seconds:0),at:0)
        }
        if healthy { _ = persist() }
        observers.append(NotificationCenter.default.addObserver(forName:AVAudioSession.interruptionNotification,object:nil,queue:.main) { [weak self] note in
            if note.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt == AVAudioSession.InterruptionType.began.rawValue { Task { @MainActor in
                guard let self, self.recording else { return }
                self.stop(); self.notice = "Recording interrupted. Captured audio retained."
            } }
        })
        observers.append(NotificationCenter.default.addObserver(forName:AVAudioSession.mediaServicesWereResetNotification,object:nil,queue:.main) { [weak self] _ in Task { @MainActor in
            guard let self, self.recording else { return }; self.stop(); self.notice = "Audio services reset. Check your retained recording."
        } })
    }
    @discardableResult private func persist() -> Bool {
        guard healthy else { return false }
        do {
            let d = try JSONEncoder().encode(data)
            if let old = try? Data(contentsOf:index), (try? JSONDecoder().decode(ProgressData.self,from:old)) != nil { try old.write(to:backup,options:.atomic) }
            try d.write(to:index,options:[.atomic,.completeFileProtectionUntilFirstUserAuthentication]); return true
        } catch { notice = "Save failed: " + error.localizedDescription; return false }
    }
    func exportLearning() throws -> URL {
        guard healthy,!recording,!processing else{throw LocalError.failure("Learning records unavailable or busy.")}
        let defaults=UserDefaults.standard
        let words=(try? JSONDecoder().decode([PersonalWord].self,from:defaults.data(forKey:"personalWordsV1") ?? Data())) ?? []
        let payload=LearningBackup(version:1,progress:data,packs:importedLessons,immersion:immersion,words:words,darija:defaults.string(forKey:"darijaKnownV1") ?? "")
        let u=fm.temporaryDirectory.appendingPathComponent("Agora-learning-"+UUID().uuidString+".json")
        try JSONEncoder().encode(payload).write(to:u,options:.atomic);return u
    }
    func mergeLearning(_ bytes:Data)throws{
        guard healthy,!recording,!processing else{throw LocalError.failure("Learning records unavailable or busy.")}
        let incoming=try JSONDecoder().decode(LearningBackup.self,from:bytes)
        guard incoming.version==1,incoming.progress.attempts.count<=20000,incoming.packs.count<=3000,incoming.immersion.count<=5000,incoming.words.count<=10000 else{throw LocalError.failure("Unsupported backup.")}
        let previous=data
        var attemptIDs=Set(data.attempts.map(\.id))
        for var a in incoming.progress.attempts where attemptIDs.insert(a.id).inserted {a.audio=nil;data.attempts.append(a)}
        data.attempts.sort{$0.date>$1.date}
        for (id,r) in incoming.progress.reviews where r.repetitions>=0 && r.interval>=0 && r.interval<=60 {if data.reviews[id]==nil || r.repetitions>(data.reviews[id]?.repetitions ?? 0){data.reviews[id]=r}}
        guard persist() else{data=previous;throw LocalError.failure("Could not save learning history.")}
        var ids=Set(allLessons.map(\.id))
        let newPacks=incoming.packs.filter{$0.id.hasPrefix("custom-") && ids.insert($0.id).inserted}
        if !newPacks.isEmpty{
            let next=importedLessons+newPacks
            guard next.count<=3000 else{throw LocalError.failure("History merged; lesson pack limit reached.")}
            try JSONEncoder().encode(next).write(to:folder.appendingPathComponent("packs.json"),options:.atomic);importedLessons=next
        }
        var immersionIDs=Set(immersion.map(\.id))
        let nextImmersion=immersion+incoming.immersion.filter{immersionIDs.insert($0.id).inserted}
        guard nextImmersion.count<=5000 else{throw LocalError.failure("History merged; immersion limit reached.")}
        try JSONEncoder().encode(nextImmersion).write(to:folder.appendingPathComponent("immersion.json"),options:.atomic);immersion=nextImmersion
        let defaults=UserDefaults.standard
        var words=(try? JSONDecoder().decode([PersonalWord].self,from:defaults.data(forKey:"personalWordsV1") ?? Data())) ?? []
        var wordIDs=Set(words.map(\.id))
        words.append(contentsOf:incoming.words.filter{wordIDs.insert($0.id).inserted})
        defaults.set(try JSONEncoder().encode(words),forKey:"personalWordsV1")
        let known=Set((defaults.string(forKey:"darijaKnownV1") ?? "").split(separator:",").map(String.init)+incoming.darija.split(separator:",").map(String.init))
        defaults.set(known.sorted().joined(separator:","),forKey:"darijaKnownV1")
    }
    func attempt(_ id: UUID) -> Attempt? { data.attempts.first { $0.id == id } }
    func edit(_ id: UUID, _ change: (inout Attempt)->Void) {
        guard healthy, let i = data.attempts.firstIndex(where:{$0.id==id}) else { return }
        change(&data.attempts[i]); _ = persist()
    }
    func startLesson(_ lesson: Lesson) -> UUID? {
        guard healthy, !recording, !processing else { return nil }
        let a = Attempt(lessonID:lesson.id,language:lesson.language,audio:nil,seconds:0)
        data.attempts.insert(a,at:0)
        guard persist() else { data.attempts.removeFirst(); return nil }
        current = a.id; elapsed = 0; return a.id
    }
    func url(_ name:String) -> URL { folder.appendingPathComponent(name) }
    func speak(_ text:String, language:Language, slow:Bool=false) {
        guard !recording else { return }; player?.stop(); speaker.stopSpeaking(at:.immediate)
        do { try AVAudioSession.sharedInstance().setCategory(.playback); try AVAudioSession.sharedInstance().setActive(true) }
        catch { notice=error.localizedDescription; return }
        let u=AVSpeechUtterance(string:text)
        guard let voice=AVSpeechSynthesisVoice(language:language.locale) else { notice="No installed voice for this language."; return }
        u.voice=voice; u.rate=slow ? 0.35:0.48; speaker.speak(u)
    }
    func begin(_ id:UUID) async {
        guard healthy,!recording,!processing,attempt(id)?.audio==nil else { return }
        guard await AVAudioApplication.requestRecordPermission() else { notice="Enable microphone access in Settings."; return }
        guard !recording,!processing,attempt(id)?.audio==nil else { return }
        do {
            let capacity=try folder.resourceValues(forKeys:[.volumeAvailableCapacityForImportantUsageKey]).volumeAvailableCapacityForImportantUsage
            if let capacity, capacity<25_000_000 { notice="Free at least 25 MB before recording."; return }
            speaker.stopSpeaking(at:.immediate); player?.stop()
            try AVAudioSession.sharedInstance().setCategory(.record); try AVAudioSession.sharedInstance().setActive(true)
            let name=id.uuidString+".m4a"
            guard !fm.fileExists(atPath:url(name).path) else { notice="Existing audio protected. Start another attempt."; return }
            let r=try AVAudioRecorder(url:url(name),settings:[AVFormatIDKey:kAudioFormatMPEG4AAC,AVSampleRateKey:44100,AVNumberOfChannelsKey:1,AVEncoderAudioQualityKey:AVAudioQuality.high.rawValue])
            r.delegate=self; r.isMeteringEnabled=true
            guard r.prepareToRecord() else { notice="Recorder preparation failed."; return }
            edit(id) { $0.audio=name }; current=id
            guard r.record() else { notice="Recording failed to start. Original file retained."; return }
            recorder=r; recording=true; elapsed=0
            timer=Timer.scheduledTimer(withTimeInterval:0.2,repeats:true) { [weak self] _ in Task { @MainActor in
                guard let self,let r=self.recorder else { return }
                r.updateMeters(); self.elapsed=r.currentTime; self.level=max(0,min(1,(r.averagePower(forChannel:0)+60)/60))
                if self.elapsed>=55 || !r.isRecording { self.stop() }
            } }
        } catch { notice=error.localizedDescription; try? AVAudioSession.sharedInstance().setActive(false) }
    }
    func stop() {
        if let r=recorder { elapsed=max(elapsed,r.currentTime); r.stop() }
        timer?.invalidate(); timer=nil; recorder=nil; recording=false; level=0
        if let id=current { edit(id) { $0.seconds=elapsed } }
        try? AVAudioSession.sharedInstance().setActive(false)
    }
    nonisolated func audioRecorderEncodeErrorDidOccur(_ recorder:AVAudioRecorder,error:Error?) {
        Task { @MainActor [weak self] in self?.stop(); self?.notice="Recording error. Check retained audio." }
    }
    func play(_ name:String) {
        guard !recording else { return }
        do { speaker.stopSpeaking(at:.immediate); player?.stop(); try AVAudioSession.sharedInstance().setCategory(.playback); try AVAudioSession.sharedInstance().setActive(true); player=try AVAudioPlayer(contentsOf:url(name)); player?.play() }
        catch { notice=error.localizedDescription }
    }
    func cancel() { generation=UUID(); recognition?.cancel(); recognition=nil; timeout?.cancel(); timeout=nil; processing=false }
    func recognize(_ id:UUID) async {
        guard !recording,!processing,let a=attempt(id),let name=a.audio else { return }
        processing=true; let token=UUID(); generation=token
        let auth=await withCheckedContinuation { (c:CheckedContinuation<SFSpeechRecognizerAuthorizationStatus,Never>) in SFSpeechRecognizer.requestAuthorization { c.resume(returning:$0) } }
        guard token==generation else { return }
        guard auth == .authorized else { processing=false; notice="Enable speech recognition in Settings."; return }
        guard let engine=SFSpeechRecognizer(locale:Locale(identifier:a.language.locale)),engine.supportsOnDeviceRecognition else { processing=false; notice="Offline speech recognition unavailable. Replay or type your response instead."; return }
        let request=SFSpeechURLRecognitionRequest(url:url(name)); request.requiresOnDeviceRecognition=true; request.shouldReportPartialResults=false
        recognition=engine.recognitionTask(with:request) { [weak self] result,error in
            let final=result?.isFinal ?? false; let text=result?.bestTranscription.formattedString
            let failure=error?.localizedDescription
            Task { @MainActor in
                guard let self,self.generation==token,self.processing else { return }
                if final,let text { self.edit(id) { $0.response=text; $0.translation="" }; self.cancel() }
                else if let failure { self.cancel(); self.notice="Recognition stopped: "+failure+". Audio retained." }
            }
        }
        timeout=Task { @MainActor [weak self] in
            do { try await Task.sleep(for:.seconds(90)) } catch { return }
            guard let self,self.generation==token,self.processing else { return }
            self.cancel(); self.notice="Recognition timed out. Audio retained."
        }
    }
    func translate(_ id:UUID) async {
        guard !processing,!recording,let a=attempt(id),a.language != .english,!a.response.isEmpty else { return }
        processing=true; let token=UUID(); generation=token
        defer { if generation==token { processing=false } }
        do {
            let engine=TranslationSession(installedSource:Locale.Language(identifier:a.language.code),target:Locale.Language(identifier:"en"))
            let result=try await engine.translate(a.response)
            guard generation==token else { return }
            edit(id) { $0.translation=result.targetText }
        } catch { if generation==token { notice="Download English and "+a.language.name+" in Apple Translate. "+error.localizedDescription } }
    }
    func finish(_ id:UUID,lesson:Lesson,remembered:Bool) {
        guard healthy,!processing,!recording,let a=attempt(id),!a.completed else { return }
        let previous=data
        guard let index=data.attempts.firstIndex(where:{$0.id==id}) else{return}
        data.attempts[index].completed=true
        var review=data.reviews[lesson.id] ?? Review()
        review.interval=remembered ? min(60,max(1,review.interval*2)) : 0
        review.due=Calendar.current.date(byAdding:.day,value:review.interval,to:Date()) ?? Date()
        review.repetitions+=1
        data.reviews[lesson.id]=review; if !persist(){data=previous}
    }
    func importPack(_ pack:LessonPack)throws {
        guard healthy,pack.version==1,!pack.lessons.isEmpty,pack.lessons.count<=300,importedLessons.count+pack.lessons.count<=3000 else{throw LocalError.failure("Unsupported or oversized lesson pack.")}
        var ids=Set(allLessons.map(\.id))
        for l in pack.lessons {
            guard l.id.hasPrefix("custom-"),l.id.count<=100,ids.insert(l.id).inserted,
            ["A1","A2","B1","B2","C1","C2"].contains(l.level ?? "A1"),
            [l.title,l.explanation,l.question,l.model,l.meaning,l.analysis].allSatisfy({!$0.trimmingCharacters(in:.whitespacesAndNewlines).isEmpty && $0.count<=4000}) else{throw LocalError.failure("Invalid or duplicate lesson: "+l.id)}
        }
        let next=importedLessons+pack.lessons
        try JSONEncoder().encode(next).write(to:folder.appendingPathComponent("packs.json"),options:.atomic)
        importedLessons=next
    }
    func saveImmersion(_ item:ImmersionItem)throws{
        guard healthy,immersion.count<5000,item.excerpt.count<=8000 else{throw LocalError.failure("Cannot save this immersion item.")}
        let next=[item]+immersion
        try JSONEncoder().encode(next).write(to:folder.appendingPathComponent("immersion.json"),options:.atomic)
        immersion=next
    }
    func next(_ lang:Language) -> Lesson? {
        let ls=allLessons.filter{$0.language==lang}.sorted { ($0.level ?? "A1") < ($1.level ?? "A1") }
        return ls.first { if let r=data.reviews[$0.id] { return r.due<=Date() }; return false }
            ?? ls.first{data.reviews[$0.id]==nil} ?? ls.min{(data.reviews[$0.id]?.due ?? .distantPast)<(data.reviews[$1.id]?.due ?? .distantPast)}
    }
}
