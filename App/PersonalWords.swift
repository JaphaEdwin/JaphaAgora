import SwiftUI
struct PersonalWord: Codable, Identifiable {
    var id=UUID()
    var french:String
    var meaning:String
    var example:String
    var due=Date()
    var interval=0
}
struct PersonalWords:View {
    @EnvironmentObject var studio:Studio
    @AppStorage("personalWordsV1") private var stored=Data()
    @State private var french=""
    @State private var meaning=""
    @State private var example=""
    @State private var revealed=Set<UUID>()
    private var words:[PersonalWord]{(try? JSONDecoder().decode([PersonalWord].self,from:stored)) ?? []}
    private func save(_ next:[PersonalWord]){if let encoded=try? JSONEncoder().encode(next){stored=encoded}}
    var body:some View {
        Form{
            Section("Capture from daily life"){
                TextField("French expression",text:$french)
                TextField("Meaning",text:$meaning)
                TextField("Your example sentence",text:$example,axis:.vertical)
                Button("Add to revision"){save(words+[PersonalWord(french:french,meaning:meaning,example:example)]);french="";meaning="";example=""}.disabled(french.trimmingCharacters(in:.whitespacesAndNewlines).isEmpty || meaning.trimmingCharacters(in:.whitespacesAndNewlines).isEmpty)
            }
            Section("Due now"){
                ForEach(words.filter{$0.due<=Date()}){word in
                    VStack(alignment:.leading,spacing:8){
                        Text(word.meaning).font(.headline)
                        Button("Reveal French"){revealed.insert(word.id)}
                        if revealed.contains(word.id){
                            Text(word.french);Text(word.example).font(.caption)
                            Button("Listen"){studio.speak(word.french,language:.french)}
                            HStack{Button("Again"){rate(word,false)};Button("Recalled"){rate(word,true)}}.buttonStyle(.borderless)
                        }
                    }
                }
            }
            Section("All saved expressions"){
                ForEach(words){word in VStack(alignment:.leading){Text(word.french);Text(word.meaning).font(.caption)}}
                .onDelete{offsets in var next=words;next.remove(atOffsets:offsets);save(next)}
                ShareLink(item:words.map{$0.french+" — "+$0.meaning+" — "+$0.example}.joined(separator:"\n")){Label("Export vocabulary",systemImage:"square.and.arrow.up")}
            }
        }.navigationTitle("My vocabulary")
    }
    private func rate(_ word:PersonalWord,_ recalled:Bool){
        var next=words
        if let i=next.firstIndex(where:{$0.id==word.id}){
            next[i].interval=recalled ? min(60,max(1,word.interval*2)):0
            next[i].due=Calendar.current.date(byAdding:.day,value:next[i].interval,to:Date()) ?? Date()
            save(next);revealed.remove(word.id)
        }
    }
}
