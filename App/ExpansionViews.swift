import SwiftUI
import UniformTypeIdentifiers
import Translation

struct ExpansionView:View {
    @EnvironmentObject var studio:Studio
    @AppStorage("language") private var language=Language.french
    @State private var importing=false
    @State private var status=""
    @State private var level="All"
    var body:some View {
        List {
            Section("Competency pathways"){
                Picker("Level",selection:$level){ForEach(["All","A1","A2","B1","B2","C1","C2"],id:\.self){Text($0).tag($0)}}
                ForEach(studio.allLessons.filter{$0.language==language && (level=="All" || ($0.level ?? "A1")==level)}){l in
                    NavigationLink{Practice(lesson:l)}label:{VStack(alignment:.leading){Text(l.title);Text((l.level ?? "A1")+" · "+l.mode.title).font(.caption).foregroundStyle(.secondary)}}
                }
                Text("Levels describe exercise difficulty, not certified proficiency. The curriculum is still expanding; these lessons alone do not establish proficiency.").font(.caption)
            }
            Section("Extend Agora"){
                Button("Import curriculum JSON"){importing=true}
                ShareLink(item:template){Label("Export lesson-pack template",systemImage:"square.and.arrow.up")}
                Text("Import original or licensed lessons. Existing lesson identifiers cannot be overwritten.").font(.caption)
                if !status.isEmpty{Text(status).font(.caption)}
            }
        }.navigationTitle("Learning pathways").fileImporter(isPresented:$importing,allowedContentTypes:[.json]){result in
            do{
                let url=try result.get();let access=url.startAccessingSecurityScopedResource();defer{if access{url.stopAccessingSecurityScopedResource()}}
                let size=try url.resourceValues(forKeys:[.fileSizeKey]).fileSize ?? 0
                guard size>0,size<=2_000_000 else{throw LocalError.failure("Lesson pack must be under 2 MB.")}
                let pack=try JSONDecoder().decode(LessonPack.self,from:Data(contentsOf:url))
                try studio.importPack(pack);status="Imported "+String(pack.lessons.count)+" lessons."
            }catch{status=error.localizedDescription}
        }
    }
    private var template:String{
        let pack=LessonPack(version:1,lessons:[Lesson(id:"custom-example-01",language:.french,mode:.thinking,title:"Example",explanation:"Explain a principle.",question:"Construct a sentence.",model:"Je peux apprendre.",meaning:"I can learn.",analysis:"Use peux with an infinitive.",openEnded:false,level:"A1")])
        let encoder=JSONEncoder();encoder.outputFormatting=[.prettyPrinted,.sortedKeys]
        return String(decoding:(try? encoder.encode(pack)) ?? Data(),as:UTF8.self)
    }
}
struct RhythmView:View {
    @EnvironmentObject var studio:Studio
    @AppStorage("language") private var language=Language.french
    @State private var title=""
    @State private var source=""
    @State private var excerpt=""
    @State private var meaning=""
    @State private var pattern=""
    @State private var reconstruction=""
    @State private var reflection=""
    @State private var hide=false
    @State private var translating=false
    @State private var status=""
    private let songs=["Bigflo & Oli · Dommage","Stromae · Papaoutai","GIMS · Sapés comme jamais","Dadju · 10/10","Nemir · Guépard","MC Solaar · Caroline","Orelsan · Basique"]
    var body:some View{
        Form{
            Section("Listen first"){
                Text("Choose a song, podcast or broadcast. Listen without reading. Enter a short excerpt you are entitled to use.")
                if language == .french {
                    ForEach(songs,id:\.self){song in Button(song){title=song}}
                }
                TextField("Title",text:$title);TextField("Artist, source or URL",text:$source)
                if let u=URL(string:source),u.scheme=="https"{Link("Open original source",destination:u)}
            }
            Section("Deconstruct"){
                Toggle("Hide source text",isOn:$hide)
                if !hide{TextField("Your short excerpt",text:$excerpt,axis:.vertical);Button("Listen to text"){studio.speak(excerpt,language:language)}.disabled(excerpt.isEmpty)}
                TextField("Meaning",text:$meaning,axis:.vertical)
                if language != .english{
                    Button("Translate offline"){Task{await translate()}}.disabled(translating || excerpt.isEmpty)
                    if translating{ProgressView()}
                }
                TextField("Structure, root or useful expression",text:$pattern,axis:.vertical)
            }
            Section("Reconstruct and reflect"){
                TextField("Create your own sentence using the pattern",text:$reconstruction,axis:.vertical)
                Button("Listen to my sentence"){studio.speak(reconstruction,language:language)}.disabled(reconstruction.isEmpty)
                TextField("What did you learn?",text:$reflection,axis:.vertical)
                Button("Save immersion session"){
                    let item=ImmersionItem(title:title,source:source,language:language,excerpt:excerpt,meaning:meaning,pattern:pattern,reconstruction:reconstruction,reflection:reflection)
                    do{try studio.saveImmersion(item);title="";source="";excerpt="";meaning="";pattern="";reconstruction="";reflection="";status="Saved."}catch{status=error.localizedDescription}
                }.disabled(title.isEmpty || excerpt.isEmpty || translating)
                Text(status).font(.caption)
            }
            Section("Saved immersion"){
                ForEach(studio.immersion.filter{$0.language==language}){i in NavigationLink(i.title){ImmersionDetail(item:i)}}
            }
        }.navigationTitle("Immersion & Rhythm")
    }
    private func translate() async{
        translating=true;defer{translating=false}
        do{
            let engine=TranslationSession(installedSource:Locale.Language(identifier:language.code),target:Locale.Language(identifier:"en"))
            let result=try await engine.translate(String(excerpt.prefix(2000)));meaning=result.targetText
        }catch{status="Offline translation unavailable. Download language models or enter meaning manually."}
    }
}
struct ImmersionDetail:View{
    @EnvironmentObject var studio:Studio
    let item:ImmersionItem
    var body:some View{
        ScrollView{VStack(alignment:.leading,spacing:12){
            Text(item.source).foregroundStyle(.secondary)
            Text(item.excerpt).textSelection(.enabled)
            Text(item.meaning);Text(item.pattern);Text(item.reconstruction);Text(item.reflection)
            Button("Listen"){studio.speak(item.excerpt,language:item.language)}
            ShareLink(item:[item.title,item.source,item.excerpt,item.meaning,item.pattern,item.reconstruction,item.reflection].joined(separator:"\n"))
        }.padding()}.navigationTitle(item.title)
    }
}
