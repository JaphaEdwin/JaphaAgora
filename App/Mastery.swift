import SwiftUI
struct MasteryLab: View {
    @EnvironmentObject var studio:Studio
    @State private var query=""
    @State private var level="A1"
    private var lessons:[Lesson] {studio.allLessons.filter{$0.language == .french}}
    private var due:[Lesson] {lessons.filter{if let r=studio.data.reviews[$0.id]{return r.due<=Date()};return false}}
    private var independent:[Lesson] {lessons.filter{(studio.data.reviews[$0.id]?.interval ?? 0)>=7}}
    var body:some View{
        List{
            Section("Recall indicators (self-rated)"){
                LabeledContent("Practiced",value:"\(lessons.filter{studio.data.reviews[$0.id] != nil}.count)/\(lessons.count)")
                LabeledContent("Review interval at least 7 days",value:String(independent.count))
                LabeledContent("Due now",value:String(due.count))
                Text("These are retention indicators, not CEFR certification.").font(.caption)
            }
            Section("Due for review"){
                if due.isEmpty{Text("No scheduled reviews due.")}
                ForEach(due){l in NavigationLink(l.title){Practice(lesson:l)}}
            }
            Section("Searchable grammar reference"){
                Picker("Level",selection:$level){ForEach(["All","A1","A2","B1","B2","C1","C2"],id:\.self){Text($0).tag($0)}}
                TextField("Search grammar",text:$query)
                ForEach(lessons.filter{l in (level=="All" || (l.level ?? "A1")==level) && (query.isEmpty || (l.title+" "+l.explanation+" "+l.model).localizedCaseInsensitiveContains(query))}){l in
                    NavigationLink{ScrollView{VStack(alignment:.leading,spacing:16){Text(l.title).font(.largeTitle.bold());Text(l.explanation);Text(l.model).font(.title2);Text(l.meaning);Text(l.analysis);Button("Listen"){studio.speak(l.model,language:.french)};NavigationLink("Practice"){Practice(lesson:l)}}.padding()}}label:{Text(l.title)}
                }
            }
        }.navigationTitle("Mastery lab")
    }
}
