import SwiftUI
struct DarijaItem: Identifiable {
    let id:String
    let topic:String
    let arabic:String
    let latin:String
    let english:String
    let note:String
}
private let darijaItems:[DarijaItem]=[
.init(id:"d01",topic:"Greetings",arabic:"السلام عليكم",latin:"salam 3likom",english:"Peace be upon you",note:"Common greeting; reply wa 3likom essalam."),
.init(id:"d02",topic:"Greetings",arabic:"واش راك؟",latin:"wach rak?",english:"How are you? (to a man)",note:"To a woman, wach raki?"),
.init(id:"d03",topic:"Greetings",arabic:"لاباس الحمد لله",latin:"labas, lhamdulillah",english:"Fine, thank God",note:"A common response to a greeting."),
.init(id:"d04",topic:"Greetings",arabic:"يعطيك الصحة",latin:"ya3tik essa7a",english:"Thank you / well done",note:"Literally a wish for health."),
.init(id:"d05",topic:"Greetings",arabic:"بسلامة",latin:"bslama",english:"Goodbye",note:"Also hear besslama."),
.init(id:"d06",topic:"Market",arabic:"شحال هذا؟",latin:"ch7al hada?",english:"How much is this?",note:"Hadi is the feminine form."),
.init(id:"d07",topic:"Market",arabic:"غالي بزاف",latin:"ghali bezzaf",english:"Very expensive",note:"Bezzaf means a lot or very."),
.init(id:"d08",topic:"Market",arabic:"عندك الخبز؟",latin:"3andek el khobz?",english:"Do you have bread?",note:"3 represents the Arabic letter ع."),
.init(id:"d09",topic:"Market",arabic:"عطيني واحد",latin:"3tini wa7ed",english:"Give me one",note:"Add a polite expression such as Allah ykhalik."),
.init(id:"d10",topic:"Market",arabic:"ما عنديش الصرف",latin:"ma 3andich essarf",english:"I don't have change",note:"Ma ... ch forms many negatives."),
.init(id:"d11",topic:"Transport",arabic:"وين راه الترام؟",latin:"win rah ettram?",english:"Where is the tram?",note:"Win means where."),
.init(id:"d12",topic:"Transport",arabic:"بعيد من هنا؟",latin:"b3id men hna?",english:"Is it far from here?",note:"Hna means here."),
.init(id:"d13",topic:"Transport",arabic:"نروح للجامعة",latin:"nrou7 lel jam3a",english:"I'm going to the university",note:"N- commonly marks first-person singular."),
.init(id:"d14",topic:"Transport",arabic:"حبس هنا",latin:"7bes hna",english:"Stop here",note:"Useful with a driver; use politely."),
.init(id:"d15",topic:"Repair conversation",arabic:"ما فهمتش",latin:"ma fhemtch",english:"I didn't understand",note:"A useful negative past form."),
.init(id:"d16",topic:"Repair conversation",arabic:"عاود من فضلك",latin:"3awed men fadlek",english:"Repeat, please",note:"Use with a speaker when clarification is needed."),
.init(id:"d17",topic:"Repair conversation",arabic:"بشوية",latin:"bchwiya",english:"Slowly / gently",note:"Ask a speaker to speak more slowly."),
.init(id:"d18",topic:"Repair conversation",arabic:"نهدر شوية بالعربية",latin:"nahder chwiya bel 3arbiya",english:"I speak a little Arabic",note:"Hder is a common Algerian verb for speaking."),
.init(id:"d19",topic:"Daily life",arabic:"راني عيان",latin:"rani 3yan",english:"I am tired (male speaker)",note:"Rani expresses a current state."),
.init(id:"d20",topic:"Daily life",arabic:"نحتاج مساعدة",latin:"ne7taj mosa3ada",english:"I need help",note:"A practical phrase; local wording can vary.")
]
struct DarijaCourse:View {
    @AppStorage("darijaKnownV1") private var known=""
    private var ids:Set<String>{Set(known.split(separator:",").map(String.init))}
    var body:some View {
        List {
            Section("Spoken Algerian Arabic"){
                Text("A starter phrase and pattern course, separate from MSA. Roman spelling varies; 3 represents ع and 7 represents ح. Confirm local Oran usage with speakers. No MSA voice is presented as authentic Darija audio.").font(.caption)
                LabeledContent("Self-rated recall",value:"\(ids.count)/\(darijaItems.count)")
            }
            ForEach(["Greetings","Market","Transport","Repair conversation","Daily life"],id:\.self){topic in
                Section(topic){
                    ForEach(darijaItems.filter{$0.topic==topic}){item in
                        NavigationLink{DarijaPractice(item:item,known:$known)}label:{VStack(alignment:.leading){Text(item.english);if ids.contains(item.id){Text("Recalled").font(.caption).foregroundStyle(.secondary)}}}
                    }
                }
            }
        }.navigationTitle("Darija")
    }
}
struct DarijaPractice:View {
    let item:DarijaItem
    @Binding var known:String
    @State private var reveal=false
    @State private var response=""
    var body:some View {
        Form{
            Text(item.english).font(.title2)
            TextField("Try saying or writing it first",text:$response)
            Button("Reveal phrase"){reveal=true}
            if reveal{
                Text(item.arabic).font(.largeTitle).environment(\.layoutDirection,.rightToLeft)
                Text(item.latin).font(.title3)
                Text(item.note)
                Text("Practise with a local speaker; record their preferred wording in your notes.").font(.caption)
                Button("I recalled it"){rate(true)}
                Button("Review again"){rate(false)}
            }
        }.navigationTitle(item.topic)
    }
    private func rate(_ recalled:Bool){var ids=Set(known.split(separator:",").map(String.init));if recalled{ids.insert(item.id)}else{ids.remove(item.id)};known=ids.sorted().joined(separator:",");reveal=false;response=""}
}
