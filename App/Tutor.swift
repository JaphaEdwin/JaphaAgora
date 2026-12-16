import Foundation
import SwiftUI
import UIKit
import UniformTypeIdentifiers
import llama

enum LocalError: LocalizedError {
    case failure(String)
    var errorDescription:String? { if case .failure(let message)=self{return message};return nil }
}
actor LocalTutor {
    func generate(path:String,prompt:String) throws -> String {
        llama_backend_init()
        defer { llama_backend_free() }
        var mp=llama_model_default_params()
        mp.n_gpu_layers=0
        mp.use_mmap=true
        guard let model=path.withCString({llama_model_load_from_file($0,mp)}) else {throw LocalError.failure("Model could not be loaded.")}
        defer {llama_model_free(model)}
        guard let vocab=llama_model_get_vocab(model) else {throw LocalError.failure("Model vocabulary unavailable.")}
        var cp=llama_context_default_params()
        cp.n_ctx=1024; cp.n_batch=256; cp.n_threads=2; cp.n_threads_batch=2
        guard let ctx=llama_init_from_model(model,cp) else {throw LocalError.failure("Not enough memory for the local model.")}
        defer {llama_free(ctx)}
        var tokens=[llama_token](repeating:0,count:768)
        let count=prompt.withCString { p in tokens.withUnsafeMutableBufferPointer{b in llama_tokenize(vocab,p,Int32(prompt.utf8.count),b.baseAddress,Int32(b.count),false,true)} }
        guard count>0,count<=768 else {throw LocalError.failure("Conversation context is too long. Start a new conversation.")}
        var offset=0
        while offset<Int(count) {
            try Task.checkCancellation()
            let size=min(256,Int(count)-offset)
            let result=tokens.withUnsafeMutableBufferPointer{b in llama_decode(ctx,llama_batch_get_one(b.baseAddress!.advanced(by:offset),Int32(size)))}
            guard result==0 else {throw LocalError.failure("Model could not process the prompt.")}
            offset+=size
        }
        guard let sampler=llama_sampler_chain_init(llama_sampler_chain_default_params()) else {throw LocalError.failure("Sampler unavailable.")}
        defer {llama_sampler_free(sampler)}
        llama_sampler_chain_add(sampler,llama_sampler_init_top_k(30))
        llama_sampler_chain_add(sampler,llama_sampler_init_temp(0.7))
        llama_sampler_chain_add(sampler,llama_sampler_init_dist(1234))
        var bytes=Data()
        for _ in 0..<144 {
            try Task.checkCancellation()
            if ProcessInfo.processInfo.thermalState == .critical || ProcessInfo.processInfo.thermalState == .serious {throw LocalError.failure("Device temperature rose. Generation stopped.")}
            var token=llama_sampler_sample(sampler,ctx,-1)
            if llama_vocab_is_eog(vocab,token){break}
            var piece=[CChar](repeating:0,count:512)
            let n=piece.withUnsafeMutableBufferPointer{b in llama_token_to_piece(vocab,token,b.baseAddress,Int32(b.count),0,false)}
            if n>0 { bytes.append(contentsOf:piece.prefix(Int(n)).map{UInt8(bitPattern:$0)}) }
            let rc=withUnsafeMutablePointer(to:&token){llama_decode(ctx,llama_batch_get_one($0,1))}
            guard rc==0 else {throw LocalError.failure("Generation interrupted. Try a shorter conversation.")}
        }
        let answer=String(decoding:bytes,as:UTF8.self).trimmingCharacters(in:.whitespacesAndNewlines)
        guard !answer.isEmpty else {throw LocalError.failure("The model returned no response.")}
        return answer
    }
}
struct TutorMessage: Codable, Identifiable {
    var id=UUID()
    let user:Bool
    let text:String
}
struct TutorView: View {
    @EnvironmentObject var studio:Studio
    @Environment(\.openURL) private var openURL
    @AppStorage("language") private var language=Language.french
    @AppStorage("tutorLevel") private var level="A1"
    @State private var messages:[TutorMessage]=[]
    @State private var draft=""
    @State private var status=""
    @State private var busy=false
    @State private var importing=false
    @State private var downloading=false
    @State private var job:Task<Void,Never>?
    @State private var downloadJob:Task<Void,Never>?
    @State private var tutor=LocalTutor()
    @State private var voiceID:UUID?
    @State private var autoSpeak=true
    private let modelURL=URL(string:"https://huggingface.co/Qwen/Qwen2.5-0.5B-Instruct-GGUF/resolve/main/qwen2.5-0.5b-instruct-q4_k_m.gguf")!
    private var dir:URL { FileManager.default.urls(for:.applicationSupportDirectory,in:.userDomainMask)[0] }
    private var model:URL {dir.appendingPathComponent("qwen2.5-0.5b-q4.gguf")}
    private var history:URL {dir.appendingPathComponent("tutor-"+language.rawValue+".json")}
    private var installed:Bool {FileManager.default.fileExists(atPath:model.path)}
    private var instruction:String {
        "You are Agora, a language practice partner. Target language: "+language.name+". Learner level: "+level+". Ask one short question at a time. Use simple language appropriate to the level. Briefly explain a clear error in English if needed. Do not invent grammar rules or claim to score pronunciation. Use Modern Standard Arabic, not dialect, when Arabic is selected. Encourage original answers."
    }
    private func clean(_ s:String)->String {s.replacingOccurrences(of:"<|",with:"").replacingOccurrences(of:"|>",with:"")}
    private var prompt:String {
        var s="<|im_start|>system\n"+instruction+"<|im_end|>\n"
        for m in messages.suffix(4) {s+="<|im_start|>"+(m.user ? "user":"assistant")+"\n"+clean(String(m.text.prefix(240)))+"<|im_end|>\n"}
        return s+"<|im_start|>assistant\n"
    }
    var body:some View {
        ScrollView {
            VStack(alignment:.leading,spacing:16){
                Text("Conversation studio").font(.largeTitle.bold())
                Text("Local AI is experimental. Verify grammar and Arabic corrections with a reliable source.").font(.footnote).foregroundStyle(.secondary)
                Picker("Language",selection:$language){ForEach(Language.allCases){Text($0.name).tag($0)}}.pickerStyle(.segmented).disabled(busy)
                Picker("Practice level",selection:$level){ForEach(["A1","A2","B1","B2","C1","C2"],id:\.self){Text($0).tag($0)}}.disabled(busy)
                GroupBox("On-device model") {
                    VStack(alignment:.leading,spacing:10){
                        Text(installed ? "Qwen 0.5B model installed":"Download approximately 400 MB over Wi-Fi, or import the official Q4_K_M GGUF.").font(.caption)
                        if !installed {
                            Button("Download local model"){downloadJob=Task{await download()}}.disabled(downloading || busy)
                            Button("Import model file"){importing=true}.disabled(downloading || busy)
                            if downloading {ProgressView();Button("Cancel download"){downloadJob?.cancel()}}
                        } else { Button("Remove downloaded model",role:.destructive){do{try FileManager.default.removeItem(at:model);status="Model removed."}catch{status=error.localizedDescription}}.disabled(busy || downloading) }
                    }.frame(maxWidth:.infinity,alignment:.leading)
                }
                ForEach(messages){m in
                    VStack(alignment:.leading,spacing:6){
                        Text(m.user ? "You":"Experimental local tutor").font(.caption.bold()).foregroundStyle(.secondary)
                        Text(m.text).textSelection(.enabled)
                        if !m.user{Button("Listen"){studio.speak(m.text,language:language)}.font(.caption)}
                    }.padding().frame(maxWidth:.infinity,alignment:.leading).background(.thinMaterial,in:RoundedRectangle(cornerRadius:16))
                }
                TextField("Say or type your response",text:$draft,axis:.vertical).textFieldStyle(.roundedBorder).disabled(busy)
                Toggle("Speak AI replies",isOn:$autoSpeak)
                if let id=voiceID,studio.recording && studio.current==id {
                    ProgressView(value:Double(studio.level))
                    Button("Stop & transcribe"){studio.stop();Task{await studio.recognize(id)}}.buttonStyle(.borderedProminent)
                } else if let id=voiceID,let a=studio.attempt(id),a.audio != nil {
                    HStack{
                        Button("Transcribe"){Task{await studio.recognize(id)}}
                        Button("New voice turn"){voiceID=nil}
                        if !a.response.isEmpty{Button("Use transcript"){draft=a.response;voiceID=nil}}
                    }.disabled(studio.processing || busy)
                    if studio.processing{ProgressView()}
                    if !a.response.isEmpty{Text(a.response).font(.subheadline).textSelection(.enabled)}
                } else {
                    Button("Record voice response"){
                        let l=Lesson(id:"tutor-voice",language:language,mode:.conversation,title:"AI voice turn",explanation:"Speak",question:"Respond",model:"",meaning:"",analysis:"",openEnded:true)
                        if let id=studio.startLesson(l){voiceID=id;Task{await studio.begin(id)}}
                    }.disabled(busy || studio.processing || studio.recording)
                }
                HStack{
                    Button("Send offline"){send()}.buttonStyle(.borderedProminent).disabled(!installed || busy || studio.recording || studio.processing || draft.trimmingCharacters(in:.whitespacesAndNewlines).isEmpty)
                    if busy {ProgressView();Button("Stop"){job?.cancel()}}
                }
                if !status.isEmpty{Text(status).font(.footnote).foregroundStyle(.secondary)}
                Button("Copy session & open ChatGPT"){
                    let transcript=messages.suffix(12).map{($0.user ? "Learner: ":"Tutor: ")+$0.text}.joined(separator:"\n")
                    UIPasteboard.general.string=instruction+"\nContinue this conversation; correct errors gently.\n"+transcript+"\nLearner: "+draft
                    openURL(URL(string:"https://chatgpt.com/")!)
                    status="Session copied. Paste it into ChatGPT to continue. No API charge from Agora."
                }.buttonStyle(.bordered).disabled(busy)
                Text("ChatGPT handoff is manual; only the text you choose to paste is shared.").font(.caption).foregroundStyle(.secondary)
                Button("New conversation",role:.destructive){messages=[];save()}.disabled(busy)
            }.padding()
        }.navigationTitle("AI tutor").navigationBarTitleDisplayMode(.inline)
        .onAppear{load()}
        .onChange(of:language){_,_ in if studio.recording && studio.current==voiceID{studio.stop()};voiceID=nil;load()}
        .onDisappear{if studio.recording && studio.current==voiceID{studio.stop()};job?.cancel()}
        .fileImporter(isPresented:$importing,allowedContentTypes:[.data]){result in
            do{let u=try result.get();let access=u.startAccessingSecurityScopedResource();defer{if access{u.stopAccessingSecurityScopedResource()}};try install(u);status="Model imported."}catch{status=error.localizedDescription}
        }
    }
    private func load(){messages=(try? JSONDecoder().decode([TutorMessage].self,from:Data(contentsOf:history))) ?? []}
    private func save(){do{try FileManager.default.createDirectory(at:dir,withIntermediateDirectories:true);try JSONEncoder().encode(messages).write(to:history,options:.atomic)}catch{status="Could not save conversation: "+error.localizedDescription}}
    private func install(_ source:URL)throws{
        let f=FileManager.default
        let size=try source.resourceValues(forKeys:[.fileSizeKey]).fileSize ?? 0
        guard size>200_000_000,size<600_000_000 else{throw LocalError.failure("Expected the small Qwen Q4 GGUF file.")}
        let h=try FileHandle(forReadingFrom:source);defer{try? h.close()}
        guard try h.read(upToCount:4)==Data("GGUF".utf8) else{throw LocalError.failure("Invalid GGUF header.")}
        try f.createDirectory(at:dir,withIntermediateDirectories:true)
        let tmp=dir.appendingPathComponent(UUID().uuidString+".partial")
        defer{try? f.removeItem(at:tmp)}
        try f.copyItem(at:source,to:tmp)
        if f.fileExists(atPath:model.path){_ = try f.replaceItemAt(model,withItemAt:tmp)}else{try f.moveItem(at:tmp,to:model)}
        var u=model;var values=URLResourceValues();values.isExcludedFromBackup=true;try? u.setResourceValues(values)
    }
    private func download() async{
        downloading=true;defer{downloading=false}
        do{
            let (u,response)=try await URLSession.shared.download(from:modelURL)
            defer{try? FileManager.default.removeItem(at:u)}
            guard (response as? HTTPURLResponse)?.statusCode==200 else{throw LocalError.failure("Model server returned an error.")}
            try Task.checkCancellation();try install(u);status="Local model installed."
        }catch{status=error.localizedDescription}
    }
    private func send(){
        guard !busy,installed else{return}
        guard ProcessInfo.processInfo.thermalState != .critical,ProcessInfo.processInfo.thermalState != .serious else{status="Device is hot. Let it cool before using local AI.";return}
        messages.append(TutorMessage(user:true,text:String(draft.prefix(400))));draft="";save()
        busy=true;status="Generating locally…"
        let p=prompt;let path=model.path
        job=Task{
            defer{busy=false;job=nil}
            do{let response=try await tutor.generate(path:path,prompt:p);try Task.checkCancellation();messages.append(TutorMessage(user:false,text:response));save();status="";if autoSpeak{studio.speak(response,language:language)}}
            catch{status=error.localizedDescription}
        }
    }
}
