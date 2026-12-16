import SwiftUI
import UIKit
enum LocalError: LocalizedError {
    case failure(String)
    var errorDescription:String? { if case .failure(let message)=self{return message};return nil }
}
struct TutorView: View {
    @EnvironmentObject var studio:Studio
    @Environment(\.openURL) private var openURL
    @State private var scenario=0
    @State private var turn=0
    @State private var draft=""
    @State private var revealed=false
    @State private var voiceID:UUID?
    @State private var status=""
    private let scenarios:[[(String,String,String)]]=[
        [("Bonjour, vous désirez ?","Je voudrais du pain, s'il vous plaît.","Use je voudrais + noun or infinitive for a polite request."),("Combien de baguettes voulez-vous ?","Deux baguettes, s'il vous plaît.","Use a number directly before a plural noun."),("Vous payez comment ?","Je paie en espèces.","En espèces means in cash.")],
        [("Qu'est-ce que vous étudiez ?","J'étudie le génie civil.","Je becomes j’ before a vowel."),("Pourquoi avez-vous choisi cette spécialité ?","Parce que je m'intéresse aux infrastructures.","Parce que introduces a reason; à + les becomes aux."),("Avez-vous compris le cours ?","Pas complètement. Pourriez-vous répéter ?","Pourriez-vous is a polite conditional request.")],
        [("Où voulez-vous aller ?","Je voudrais aller à l'université.","Use aller à for a destination."),("Vous prenez le tram ou le bus ?","Je prends le tram.","Prendre: je prends, vous prenez."),("Vous connaissez le chemin ?","Non, pourriez-vous m'indiquer le chemin ?","Use the conditional to ask politely.")]
    ]
    private var current:(String,String,String){scenarios[scenario][turn]}
    var body:some View{
        ScrollView { VStack(alignment:.leading,spacing:16){
            Text("French conversation studio").font(.largeTitle.bold())
            Text("Guided offline role-play. Responses are compared with examples, not graded by AI.").font(.footnote).foregroundStyle(.secondary)
            Picker("Scenario",selection:$scenario){Text("Market").tag(0);Text("University").tag(1);Text("Transport").tag(2)}.pickerStyle(.segmented).disabled(studio.recording || studio.processing)
            Text("Turn \(turn+1) of \(scenarios[scenario].count)").font(.caption)
            Text(current.0).font(.title2)
            Button("Listen to question"){studio.speak(current.0,language:.french)}.buttonStyle(.bordered)
            TextField("Construct your own response",text:$draft,axis:.vertical).textFieldStyle(.roundedBorder)
            if let id=voiceID,studio.recording && studio.current==id {
                Button("Stop & retain"){studio.stop()}.buttonStyle(.borderedProminent)
            } else if let id=voiceID,let a=studio.attempt(id),a.audio != nil {
                Button("Replay"){if let audio=a.audio{studio.play(audio)}}
                Button("Transcribe"){Task{await studio.recognize(id)}}.disabled(studio.processing)
                if !a.response.isEmpty{Button("Use transcript"){draft=a.response}}
            } else {
                Button("Record response"){
                    let l=Lesson(id:"guided-voice",language:.french,mode:.conversation,title:"Guided voice",explanation:"Respond naturally",question:current.0,model:current.1,meaning:"",analysis:current.2,openEnded:true)
                    if let id=studio.startLesson(l){voiceID=id;Task{await studio.begin(id)}}
                }.disabled(studio.processing || studio.recording)
            }
            Button(revealed ? "Hide example":"Compare with example"){revealed.toggle()}.buttonStyle(.borderedProminent)
            if revealed {
                Text(current.1).font(.title3)
                Text(current.2)
                Button("Hear example"){studio.speak(current.1,language:.french)}
                Text("Other valid answers are possible.").font(.caption)
                Button("Save & next turn"){
                    if let id=voiceID ?? studio.startLesson(Lesson(id:"guided-voice",language:.french,mode:.conversation,title:"Guided voice",explanation:"Respond",question:current.0,model:current.1,meaning:"",analysis:current.2)){studio.edit(id){$0.response=draft;$0.completed=true}}
                    turn=(turn+1)%scenarios[scenario].count;reset()
                }.buttonStyle(.borderedProminent).disabled(studio.recording || studio.processing || draft.trimmingCharacters(in:.whitespacesAndNewlines).isEmpty)
            }
            Button("Copy conversation prompt & open ChatGPT"){
                UIPasteboard.general.string="Act as a French tutor. Ask one question at a time, explain errors accurately in English, and adapt to my level. Scenario: "+["market","university","transport"][scenario]+". Question: "+current.0+". My answer: "+draft
                openURL(URL(string:"https://chatgpt.com/")!);status="Prompt copied. Paste it into ChatGPT."
            }.buttonStyle(.bordered)
            Text(status).font(.caption)
        }.padding() }.navigationTitle("Conversation")
        .onChange(of:scenario){_,_ in turn=0;reset()}
        .onDisappear{if studio.recording && studio.current==voiceID{studio.stop()}}
    }
    private func reset(){draft="";revealed=false;voiceID=nil}
}
