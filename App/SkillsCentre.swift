import SwiftUI
struct SkillTask: Identifiable {
    let id:String
    let level:String
    let skill:String
    let passage:String
    let prompt:String
    let model:String
    let criteria:String
}
private let skillTasks:[SkillTask] = [
.init(id:"a1-l",level:"A1",skill:"Listening",passage:"Le tram part à huit heures. Le billet coûte quarante dinars.",prompt:"Without seeing the text, identify the departure time and price.",model:"Eight o’clock; forty dinars.",criteria:"Identify both details without replaying more than twice."),
.init(id:"a1-r",level:"A1",skill:"Reading",passage:"La bibliothèque est ouverte du dimanche au jeudi, de neuf heures à seize heures. Elle est fermée le vendredi.",prompt:"When can you visit? When is it closed?",model:"Sunday to Thursday, 9–16; Friday is closed.",criteria:"Identify days and hours correctly."),
.init(id:"a1-s",level:"A1",skill:"Speaking",passage:"",prompt:"Introduce yourself, your country, your studies and your city without notes.",model:"Bonjour, je m'appelle Japha. Je viens d'Ouganda. J'étudie le génie civil à Oran.",criteria:"Four understandable facts; simple connected sentences; no reading."),
.init(id:"a1-w",level:"A1",skill:"Writing",passage:"",prompt:"Write a short message asking a classmate when and where the class begins.",model:"Salut, à quelle heure commence le cours ? Dans quelle salle ? Merci !",criteria:"Both questions are clear and appropriately phrased."),
.init(id:"a2-l",level:"A2",skill:"Listening",passage:"Le cours de demain est reporté à lundi prochain. Il aura lieu dans la salle douze au lieu de la salle huit. Apportez vos cahiers.",prompt:"Identify the new day, room and required item.",model:"Next Monday, room 12, notebooks.",criteria:"Recall all three details."),
.init(id:"a2-r",level:"A2",skill:"Reading",passage:"Pour obtenir votre carte d'étudiant, présentez une pièce d'identité et votre certificat d'inscription au bureau administratif avant midi.",prompt:"What documents are needed, where and by when?",model:"Identity document and enrolment certificate; administrative office; before noon.",criteria:"Identify the two documents, place and deadline."),
.init(id:"a2-s",level:"A2",skill:"Speaking",passage:"",prompt:"Explain what you did yesterday and what you plan to do tomorrow.",model:"Hier, j'ai étudié à la bibliothèque. Demain, je vais retrouver mes amis après le cours.",criteria:"Distinguish past and future; connect at least four original sentences."),
.init(id:"a2-w",level:"A2",skill:"Writing",passage:"",prompt:"Write a message explaining why you missed a class and asking for notes.",model:"Bonjour, je n'ai pas pu assister au cours hier parce que j'étais malade. Pourriez-vous m'envoyer vos notes ? Merci.",criteria:"Reason, request, appropriate greeting and closing."),
.init(id:"b1-l",level:"B1",skill:"Listening",passage:"Le responsable a expliqué que les travaux prendraient deux semaines. Pendant cette période, les étudiants devraient utiliser l'entrée principale. Toutefois, la bibliothèque resterait accessible.",prompt:"Summarise the duration, temporary instruction and exception.",model:"Two weeks; use the main entrance; library remains accessible.",criteria:"Summarise all key information in your own words."),
.init(id:"b1-r",level:"B1",skill:"Reading",passage:"Bien que les transports collectifs soient souvent moins coûteux, leur efficacité dépend de la fréquence des passages et de la qualité des correspondances. Une amélioration du service peut donc réduire le recours à la voiture.",prompt:"Identify the main argument and two factors affecting effectiveness.",model:"Better public transport may reduce car use; frequency and connections matter.",criteria:"Distinguish claim from supporting details."),
.init(id:"b1-s",level:"B1",skill:"Speaking",passage:"",prompt:"Describe a difficulty you encountered after arriving in a new city, how you solved it and what you learned.",model:"À mon arrivée, je ne connaissais pas le réseau de transport. J'ai demandé de l'aide à un étudiant, puis j'ai appris à prendre le tram.",criteria:"Narrate coherently for two minutes, with past tenses and connectors."),
.init(id:"b1-w",level:"B1",skill:"Writing",passage:"",prompt:"Write 120–160 words asking your department to clarify a timetable conflict.",model:"Madame, Monsieur, je me permets de vous contacter au sujet d'un conflit entre deux cours. Pourriez-vous préciser quelle séance je dois suivre ?",criteria:"State the problem, relevant details and request; organise paragraphs. Model is an opening, not a full answer."),
.init(id:"b2-l",level:"B2",skill:"Listening",passage:"Le projet de réaménagement pourrait améliorer la sécurité des piétons. Cependant, son coût initial est élevé et les bénéfices dépendront de l'entretien à long terme. Il convient donc de comparer plusieurs solutions avant de prendre une décision.",prompt:"Explain the proposal, reservations and recommended decision process in French.",model:"Le projet pourrait renforcer la sécurité, mais son coût et l'entretien doivent être évalués. Il faut comparer les options.",criteria:"Capture uncertainty, contrast and recommendation."),
.init(id:"b2-r",level:"B2",skill:"Reading",passage:"L'augmentation de la capacité routière peut soulager un embouteillage à court terme. Toutefois, si elle encourage davantage de déplacements en voiture, une partie des gains risque de disparaître. L'évaluation doit donc porter sur plusieurs années et tenir compte des solutions alternatives.",prompt:"Explain the author's reasoning and what evidence would be needed.",model:"Le bénéfice immédiat peut être compensé par une hausse de la demande. Il faudrait des données sur le trafic à long terme et les autres modes.",criteria:"Identify mechanism, qualification and evidence needs."),
.init(id:"b2-s",level:"B2",skill:"Speaking",passage:"",prompt:"Defend a transport policy for three minutes, then give the strongest counterargument and respond.",model:"Je privilégierais les transports collectifs, car ils peuvent réduire la congestion. Certes, leur financement représente un défi, mais une analyse à long terme est nécessaire.",criteria:"Clear position, evidence or examples, counterargument and nuanced conclusion."),
.init(id:"b2-w",level:"B2",skill:"Writing",passage:"",prompt:"Write a 250-word argument comparing two urban transport investments.",model:"Présentez les deux options, leurs coûts et avantages, puis formulez une recommandation justifiée.",criteria:"Coherent structure, developed arguments, concession, register and grammatical control."),
.init(id:"c1-l",level:"C1",skill:"Listening",passage:"Les résultats préliminaires ne permettent pas d'écarter l'hypothèse d'un biais de sélection. Si les tendances observées semblent encourageantes, leur généralisation demeure subordonnée à la représentativité de l'échantillon et à la validation du protocole.",prompt:"Explain the implicit limits of the findings and the conditions for generalisation.",model:"Les tendances ne suffisent pas à établir une conclusion générale; il faut vérifier l'échantillon, le protocole et le biais potentiel.",criteria:"Distinguish evidence, caveat and inference."),
.init(id:"c1-r",level:"C1",skill:"Reading",passage:"L'efficacité d'une infrastructure ne saurait être appréciée indépendamment des usages qu'elle suscite. Une intervention techniquement optimale peut se révéler socialement inadéquate si elle néglige les besoins des populations périphériques.",prompt:"Explain the implicit criticism of purely technical optimisation.",model:"L'optimisation technique ne garantit pas l'adéquation sociale; il faut considérer les usages et l'accès des populations.",criteria:"Identify implicit argument and articulate its implications."),
.init(id:"c1-s",level:"C1",skill:"Speaking",passage:"",prompt:"Give a structured five-minute technical briefing distinguishing assumptions, evidence, limitations and recommendations.",model:"Les résultats suggèrent une amélioration, sous réserve de la validité des hypothèses. Il conviendrait de procéder à une vérification indépendante.",criteria:"Precise register, fluent organisation, qualified claims and response to objections."),
.init(id:"c1-w",level:"C1",skill:"Writing",passage:"",prompt:"Write a 350-word synthesis of two independently sourced French articles on urban mobility.",model:"Présentez les thèses, comparez les preuves, distinguez les divergences et concluez sans extrapolation abusive.",criteria:"Accurate attribution, synthesis rather than juxtaposition, nuance, cohesion and precise language.")
]
struct SkillsCentre: View {
    var body:some View {
        List {
            Section("Four-skill diagnostics"){
                Text("Original practice tasks with self-review rubrics. Not a certified placement exam. Listening uses synthetic speech; open responses need human or external review.").font(.caption)
                ForEach(["A1","A2","B1","B2","C1"],id:\.self){level in
                    NavigationLink(level){List(skillTasks.filter{$0.level==level}){task in NavigationLink(task.skill){SkillPractice(task:task)}}.navigationTitle(level+" diagnostics")}
                }
            }
            Section("Field missions — Algeria"){
                ForEach(["Ask a shopkeeper the price of three items and repeat the total.","Ask a classmate to explain a timetable change in French.","Ask for directions to an unfamiliar campus building and repeat the route.","Summarise a lecture to a classmate and ask them to correct your understanding.","Read a French engineering article and explain one concept aloud."],id:\.self){mission in NavigationLink{MissionPractice(mission:mission)}label:{Text(mission)}}
            }
            Section("Authentic immersion"){
                Link("RFI — French learning",destination:URL(string:"https://francaisfacile.rfi.fr/")!)
                Link("TV5MONDE — Learn French",destination:URL(string:"https://apprendre.tv5monde.com/")!)
                Text("External resources require connectivity. Listen first, summarise, then verify against the original.").font(.caption)
                NavigationLink("Save your immersion notes"){RhythmView()}
            }
        }.navigationTitle("Skills centre")
    }
}
struct SkillPractice: View {
    @EnvironmentObject var studio:Studio
    let task:SkillTask
    @State private var response=""
    @State private var reveal=false
    @State private var status=""
    var body:some View {
        Form {
            Section(task.level+" · "+task.skill){
                if task.skill=="Listening"{Button("Play passage"){studio.speak(task.passage,language:.french)}; if reveal{Text(task.passage)}}
                else if !task.passage.isEmpty{Text(task.passage)}
                Text(task.prompt)
                TextField("Write your response or speaking reflection",text:$response,axis:.vertical)
                Button("Reveal model and rubric"){reveal=true}.disabled(response.trimmingCharacters(in:.whitespacesAndNewlines).isEmpty)
            }
            if reveal{
                Section("Review"){Text(task.model);Text(task.criteria)
                    Button("Save practice record"){
                        let l=Lesson(id:"skill-"+task.id,language:.french,mode:.writing,title:task.skill,explanation:task.criteria,question:task.prompt,model:task.model,meaning:"",analysis:task.criteria,openEnded:true,level:task.level)
                        if let id=studio.startLesson(l){studio.edit(id){$0.response=response;$0.completed=true};status="Practice saved; no automated proficiency score."}
                    }.disabled(!status.isEmpty)
                    Text(status).font(.caption)
                }
            }
        }.navigationTitle(task.skill)
    }
}
struct MissionPractice:View {
    @EnvironmentObject var studio:Studio
    let mission:String
    @State private var reflection=""
    @State private var saved=false
    var body:some View{
        Form{Text(mission);TextField("What did you say, hear and learn?",text:$reflection,axis:.vertical)
            Button("Save field notes"){
                let l=Lesson(id:"field-mission",language:.french,mode:.conversation,title:"Field mission",explanation:mission,question:mission,model:"",meaning:"",analysis:"",openEnded:true)
                if let id=studio.startLesson(l){studio.edit(id){$0.response=mission;$0.reflection=reflection;$0.completed=true};saved=true}
            }.disabled(saved || reflection.trimmingCharacters(in:.whitespacesAndNewlines).isEmpty)
        }.navigationTitle("Field mission")
    }
}
