import SwiftUI

@main struct AgoraApp: App {
    @StateObject private var studio=Studio()
    var body:some Scene { WindowGroup { Home().environmentObject(studio).tint(Color(red:0.08,green:0.40,blue:0.31)) } }
}
struct Home: View {
    @AppStorage("agoraRoute") private var agoraRoute=""
    @State private var voiceRoute=""
    @EnvironmentObject var studio:Studio
    @AppStorage("language") private var language=Language.french
    @AppStorage("goal") private var goal=15
    @AppStorage("welcomed") private var welcomed=false
    private var lessons:[Lesson] { studio.allLessons.filter{$0.language==language} }
    private var today:[Attempt] { studio.data.attempts.filter{Calendar.current.isDateInToday($0.date)} }
    private var completed:Int { today.filter{$0.completed}.count }
    var body:some View {
        TabView {
            NavigationStack {
                ScrollView {
                    VStack(alignment:.leading,spacing:20) {
                        Text("YOUR COMMUNICATION LAB").font(.caption.bold()).foregroundStyle(.secondary)
                        Text("Find your voice.").font(.largeTitle.bold())
                        Text("Discover patterns. Construct ideas. Speak with purpose.").foregroundStyle(.secondary)
                        Picker("Language",selection:$language) { ForEach(Language.allCases){Text($0.name).tag($0)} }.pickerStyle(.segmented)
                        VStack(alignment:.leading,spacing:12) {
                            Text("YOUR NEXT STEP").font(.caption.bold())
                            if let next=studio.next(language) {
                                Text(next.title).font(.title2.bold())
                                Text("\(goal) min daily goal · \(completed) exercises completed today").font(.subheadline)
                                NavigationLink { Practice(lesson:next) } label:{Text("Begin guided practice").frame(maxWidth:.infinity).padding(12).background(.white,in:RoundedRectangle(cornerRadius:12)).foregroundStyle(.black)}
                            }
                        }.padding(22).foregroundStyle(.white).frame(maxWidth:.infinity,alignment:.leading).background(Color(red:0.08,green:0.27,blue:0.22),in:RoundedRectangle(cornerRadius:24))
                        NavigationLink { TutorView() } label: {
                            HStack {
                                Image(systemName:"bubble.left.and.bubble.right.fill").font(.title2)
                                VStack(alignment:.leading) { Text("Conversation studio").font(.headline); Text("Native voice · No model download").font(.caption).foregroundStyle(.secondary) }
                                Spacer(); Image(systemName:"chevron.right")
                            }.padding().background(.thinMaterial,in:RoundedRectangle(cornerRadius:16))
                        }.buttonStyle(.plain)
                        NavigationLink { MasteryLab() } label:{Label("Mastery lab & grammar reference",systemImage:"brain.head.profile").frame(maxWidth:.infinity,alignment:.leading).padding().background(.thinMaterial,in:RoundedRectangle(cornerRadius:16))}.buttonStyle(.plain)
                        NavigationLink { ExpansionView() } label:{Label("French academy & lesson packs",systemImage:"map").frame(maxWidth:.infinity,alignment:.leading).padding().background(.thinMaterial,in:RoundedRectangle(cornerRadius:16))}.buttonStyle(.plain)
                        NavigationLink { RhythmView() } label:{Label("Immersion & Rhythm",systemImage:"headphones").frame(maxWidth:.infinity,alignment:.leading).padding().background(.thinMaterial,in:RoundedRectangle(cornerRadius:16))}.buttonStyle(.plain)
                        NavigationLink { SkillsCentre() } label:{Label("Skills centre & field missions",systemImage:"graduationcap").frame(maxWidth:.infinity,alignment:.leading).padding().background(.thinMaterial,in:RoundedRectangle(cornerRadius:16))}.buttonStyle(.plain)
                        NavigationLink { PersonalWords() } label:{Label("My vocabulary",systemImage:"text.book.closed").frame(maxWidth:.infinity,alignment:.leading).padding().background(.thinMaterial,in:RoundedRectangle(cornerRadius:16))}.buttonStyle(.plain)
                        NavigationLink { DarijaCourse() } label:{Label("Algerian Darija · everyday speech",systemImage:"globe").frame(maxWidth:.infinity,alignment:.leading).padding().background(.thinMaterial,in:RoundedRectangle(cornerRadius:16))}.buttonStyle(.plain)
                        Text("Learning path").font(.title2.bold())
                        NavigationLink { LessonList(language:language,mode:nil) } label:{
                            HStack { Image(systemName:"list.number").font(.title2); VStack(alignment:.leading) { Text("From patterns to expression").font(.headline); Text("\(lessons.count) guided lessons · recommended order").font(.caption).foregroundStyle(.secondary) }; Spacer(); Image(systemName:"chevron.right") }.padding().background(.thinMaterial,in:RoundedRectangle(cornerRadius:16))
                        }.buttonStyle(.plain)
                        Text("Training grounds").font(.title2.bold())
                        LazyVGrid(columns:[GridItem(.flexible()),GridItem(.flexible())],spacing:12) {
                            ForEach(Mode.allCases.filter{m in lessons.contains{$0.mode==m}}) { mode in
                                NavigationLink { LessonList(language:language,mode:mode) } label:{
                                    VStack(alignment:.leading,spacing:10){Image(systemName:mode.icon).font(.title2);Text(mode.title).font(.headline);Text("Explore & practice").font(.caption).foregroundStyle(.secondary)}.frame(maxWidth:.infinity,alignment:.leading).padding(16).background(.thinMaterial,in:RoundedRectangle(cornerRadius:18))
                                }.buttonStyle(.plain)
                            }
                        }
                    }.padding()
                }.navigationTitle("Agora")
            }.tabItem{Label("Today",systemImage:"house")}
            NavigationStack {
                List {
                    Section("Practice history") {
                        if studio.data.attempts.isEmpty { ContentUnavailableView("No practice yet",systemImage:"waveform",description:Text("Begin a guided lesson.")) }
                        ForEach(studio.data.attempts) { a in NavigationLink { HistoryDetail(id:a.id) } label:{
                            VStack(alignment:.leading,spacing:4){Text(studio.allLessons.first{$0.id==a.lessonID}?.title ?? "Recovered audio").font(.headline);Text(a.language.name+" · "+a.date.formatted(date:.abbreviated,time:.shortened)).font(.caption).foregroundStyle(.secondary);Text(a.completed ? "Completed":"Draft").font(.caption)}
                        } }
                    }
                }.navigationTitle("Library")
            }.tabItem{Label("Library",systemImage:"books.vertical")}
            NavigationStack {
                List {
                    Section("Actual practice") {
                        LabeledContent("Completed exercises",value:String(studio.data.attempts.filter{$0.completed}.count))
                        LabeledContent("Recorded minutes",value:String(format:"%.1f",studio.data.attempts.reduce(0){$0+$1.seconds}/60))
                        ForEach(Language.allCases) { l in
                            let ls=studio.allLessons.filter{$0.language==l}
                            let n=ls.filter{studio.data.reviews[$0.id] != nil}.count
                            VStack(alignment:.leading){LabeledContent(l.name,value:"\(n)/\(ls.count) practiced");ProgressView(value:Double(n),total:Double(max(1,ls.count)))}
                        }
                    }
                    Section("Review") {
                        ForEach(studio.allLessons.filter{if let r=studio.data.reviews[$0.id]{return r.due<=Date()};return false}) { l in NavigationLink(l.title){Practice(lesson:l)} }
                        Text("Review dates are based on your own recall rating, not a certified proficiency assessment.").font(.footnote).foregroundStyle(.secondary)
                    }
                    Section("Data portability"){NavigationLink("Backup and restore"){BackupView()}}
                    Section("Preferences"){Stepper("Daily goal: \(goal) min",value:$goal,in:5...60,step:5);Text("MSA is not Algerian Darija. Speech recognition is not pronunciation scoring. Offline availability depends on the installed language models.")}
                }.navigationTitle("Progress")
            }.tabItem{Label("Progress",systemImage:"chart.bar")}
        }.onChange(of:agoraRoute, initial:true){_,value in if !value.isEmpty { voiceRoute=value; agoraRoute="" } }
        .sheet(isPresented:Binding(get:{welcomed && !voiceRoute.isEmpty},set:{if !$0{voiceRoute=""}})){
            NavigationStack {
                Group {
                    if voiceRoute=="conversation" { TutorView() }
                    else if voiceRoute=="review" { MasteryLab() }
                    else if let next=studio.next(.french) { Practice(lesson:next) }
                    else { Text("No lesson available") }
                }.toolbar { ToolbarItem(placement:.cancellationAction){Button("Close"){voiceRoute=""}} }
            }
        }.sheet(isPresented:Binding(get:{!welcomed},set:{if !$0{welcomed=true}})){
            ScrollView { VStack(alignment:.leading,spacing:20){
                Image(systemName:"waveform").font(.system(size:54))
                Text("Welcome to Agora").font(.largeTitle.bold())
                Text("Think first. Discover the structure. Speak from understanding.")
                Picker("Start with",selection:$language){ForEach(Language.allCases){Text($0.name).tag($0)}}
                Stepper("Daily goal: \(goal) min",value:$goal,in:5...60,step:5)
                Text("French sentence construction, Arabic roots and English communication. You can practice without granting permissions; microphone and speech access are requested only when needed.").font(.footnote).foregroundStyle(.secondary)
                Button("Start learning"){welcomed=true}.buttonStyle(.borderedProminent)
            }.padding(28)}
        }.alert("Agora",isPresented:Binding(get:{!studio.notice.isEmpty},set:{if !$0{studio.notice=""}})){Button("OK"){studio.notice=""}} message:{Text(studio.notice)}
    }
}
struct LessonList:View {
    let language:Language;let mode:Mode?
    @EnvironmentObject var studio:Studio
    var body:some View {
        List(studio.allLessons.filter{$0.language==language && (mode==nil || $0.mode==mode)}){l in
            NavigationLink {Practice(lesson:l)} label:{
                VStack(alignment:.leading,spacing:4){Text(l.title).font(.headline);Text(l.mode.title+(studio.data.reviews[l.id] == nil ? " · New":" · Practiced")).font(.caption).foregroundStyle(.secondary)}
            }
        }.navigationTitle(mode?.title ?? "Learning path")
    }
}
struct Practice:View {
    @EnvironmentObject var studio:Studio
    let lesson:Lesson
    @State private var id:UUID?
    @State private var revealed=false
    @State private var slow=false
    @State private var draft=""
    @State private var reflection=""
    @Environment(\.dismiss) private var dismiss
    private var attempt:Attempt?{id.flatMap{studio.attempt($0)}}
    private var rtl:LayoutDirection{lesson.language == .arabic ? .rightToLeft:.leftToRight}
    var body:some View {
        ScrollView {
            VStack(alignment:.leading,spacing:18){
                Text(lesson.language.name+" · "+lesson.mode.title).font(.caption.bold()).foregroundStyle(.secondary)
                Text(lesson.title).font(.largeTitle.bold())
                stage("1","Discover"){Text(lesson.explanation).textSelection(.enabled);Button("Listen to explanation"){studio.speak(lesson.explanation,language:.english)}.buttonStyle(.bordered)}
                stage("2","Construct"){
                    Text(lesson.question).font(.headline)
                    if lesson.mode == .listening { Button("Listen without reading"){studio.speak(lesson.model,language:lesson.language,slow:slow)}.buttonStyle(.borderedProminent) }
                    if lesson.mode == .pronunciation { Button("Hear model first"){studio.speak(lesson.model,language:lesson.language,slow:slow)}.buttonStyle(.bordered) }
                    Toggle("Slow audio",isOn:$slow)
                    TextField("Type your response (optional)",text:$draft,axis:.vertical).textFieldStyle(.roundedBorder).environment(\.layoutDirection,rtl).disabled(studio.processing || studio.recording)
                    if let id {
                        if attempt?.audio == nil || studio.recording && studio.current==id {
                            VStack(spacing:10){
                                if studio.recording && studio.current==id { Text(String(format:"%02d:%02d",Int(studio.elapsed)/60,Int(studio.elapsed)%60)).font(.system(size:32,weight:.medium,design:.monospaced));ProgressView(value:Double(studio.level)) }
                                Button {if studio.recording{studio.stop()}else{Task{await studio.begin(id)}}} label:{Label(studio.recording ? "Stop & retain":"Speak now",systemImage:studio.recording ? "stop.circle.fill":"mic.circle.fill").frame(maxWidth:.infinity)}.buttonStyle(.borderedProminent).disabled(studio.processing || (studio.recording && studio.current != id))
                                Text("Up to 55 seconds per recording").font(.caption).foregroundStyle(.secondary)
                            }
                        } else if let audio=attempt?.audio {
                            HStack {Button("Replay"){studio.play(audio)};Button("Transcribe"){Task{await studio.recognize(id)}}}.buttonStyle(.bordered).disabled(studio.recording || studio.processing)
                            if !studio.recording {ShareLink(item:studio.url(audio)){Label("Export recording",systemImage:"square.and.arrow.up")}}
                            if let text=attempt?.response,!text.isEmpty {Text("Recognized words").font(.caption.bold());Text(text).textSelection(.enabled).environment(\.layoutDirection,rtl);Button("Use transcript as my response"){draft=text}.buttonStyle(.bordered)}
                        }
                    }else{Button("Start an attempt"){id=studio.startLesson(lesson)}.buttonStyle(.borderedProminent)}
                    if studio.processing {HStack{ProgressView();Text("Processing on device");Spacer();Button("Cancel"){studio.cancel()}}}
                }
                stage("3","Compare"){
                    Button(revealed ? "Hide model":"Reveal model"){revealed.toggle()}.buttonStyle(.borderedProminent)
                    if revealed {
                        Text(lesson.model).font(.title2.weight(.medium)).frame(maxWidth:.infinity,alignment:lesson.language == .arabic ? .trailing:.leading).environment(\.layoutDirection,rtl).textSelection(.enabled)
                        Text(lesson.meaning).foregroundStyle(.secondary)
                        Button("Listen to model"){studio.speak(lesson.model,language:lesson.language,slow:slow)}.buttonStyle(.bordered)
                        Text(lesson.analysis).font(.subheadline)
                        Text(lesson.openEnded ? "This is one possible answer. Evaluate your reasoning and clarity.":"Compare meaning and structure. Alternative correct answers may exist.").font(.caption).foregroundStyle(.secondary)
                    }
                }
                stage("4","Reflect & retain"){
                    TextField("What will you improve next?",text:$reflection,axis:.vertical).textFieldStyle(.roundedBorder)
                    if let id, lesson.language != .english,!draft.isEmpty {
                        Button("Translate my response"){studio.edit(id){$0.response=draft};Task{await studio.translate(id)}}.disabled(studio.processing || studio.recording)
                        if let translation=attempt?.translation,!translation.isEmpty{Text(translation).textSelection(.enabled)}
                    }
                    if let id, attempt?.completed != true {
                        HStack {
                            Button("Review again"){finish(id,false)}.buttonStyle(.bordered)
                            Button("I recalled it"){finish(id,true)}.buttonStyle(.borderedProminent)
                        }.disabled(!revealed || studio.recording || studio.processing)
                        Text("Choose honestly. Your rating determines the next review date.").font(.caption).foregroundStyle(.secondary)
                    } else if attempt?.completed == true {Label("Practice saved",systemImage:"checkmark.circle.fill").foregroundStyle(.green);Button("Return to path"){dismiss()}}
                }
            }.padding()
        }.navigationTitle("Practice").navigationBarTitleDisplayMode(.inline).onAppear{if id==nil{id=studio.startLesson(lesson)}}.onDisappear{
            if studio.recording && studio.current==id{studio.stop()}
            if let id,attempt?.completed != true{studio.edit(id){if !draft.isEmpty{$0.response=draft};$0.reflection=reflection}}
        }
    }
    private func finish(_ id:UUID,_ remembered:Bool){studio.edit(id){if !draft.isEmpty{$0.response=draft};$0.reflection=reflection};studio.finish(id,lesson:lesson,remembered:remembered)}
    private func stage<C:View>(_ number:String,_ title:String,@ViewBuilder content:()->C)->some View {
        VStack(alignment:.leading,spacing:12){HStack{Text(number).font(.caption.bold()).padding(8).background(.thinMaterial,in:Circle());Text(title).font(.headline)};content()}.padding().frame(maxWidth:.infinity,alignment:.leading).background(.thinMaterial,in:RoundedRectangle(cornerRadius:18))
    }
}
struct HistoryDetail:View {
    @EnvironmentObject var studio:Studio
    let id:UUID
    var body:some View {
        if let a=studio.attempt(id){
            ScrollView{VStack(alignment:.leading,spacing:16){
                Text(studio.allLessons.first{$0.id==a.lessonID}?.title ?? "Recovered recording").font(.title.bold())
                Text(a.response.isEmpty ? "No saved response":a.response).textSelection(.enabled)
                if !a.translation.isEmpty{Text(a.translation).textSelection(.enabled)}
                if !a.reflection.isEmpty{Text(a.reflection).foregroundStyle(.secondary)}
                if let audio=a.audio{Button("Replay recording"){studio.play(audio)}.buttonStyle(.borderedProminent);ShareLink(item:studio.url(audio)){Label("Export original audio",systemImage:"square.and.arrow.up")}}
                ShareLink(item:a.response+"\n"+a.translation+"\n"+a.reflection){Label("Export notes",systemImage:"square.and.arrow.up")}
            }.padding()}.navigationTitle("Practice record")
        }else{ContentUnavailableView("Record unavailable",systemImage:"doc")}
    }
}
