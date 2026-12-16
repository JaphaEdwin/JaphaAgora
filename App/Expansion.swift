import SwiftUI
import UniformTypeIdentifiers
import Translation

let advancedLessons:[Lesson] = [
.init(id:"fx01",language:.french,mode:.sentences,title:"Past experience",explanation:"Use avoir plus a past participle for many completed actions.",question:"Say: Yesterday I understood the lesson.",model:"Hier, j’ai compris le cours.",meaning:"Yesterday I understood the lesson.",analysis:"Compris is the past participle of comprendre.",level:"A2"),
.init(id:"fx02",language:.french,mode:.thinking,title:"Past background and event",explanation:"The imparfait describes background; the passé composé presents a completed event.",question:"Say: I was studying when my friend arrived.",model:"J’étudiais quand mon ami est arrivé.",meaning:"I was studying when my friend arrived.",analysis:"Étudiais gives background; est arrivé marks the event.",level:"B1"),
.init(id:"fx03",language:.french,mode:.debate,title:"Concession",explanation:"Bien que introduces concession and normally takes the subjunctive.",question:"Explain why a project can be useful despite its cost.",model:"Bien que le projet soit coûteux, il peut améliorer la mobilité.",meaning:"Although the project is expensive, it can improve mobility.",analysis:"Soit is the subjunctive of être.",openEnded:true,level:"B2"),
.init(id:"fx04",language:.french,mode:.oratory,title:"Qualify a conclusion",explanation:"Distinguish evidence, assumptions and conclusions.",question:"Explain the limits of a structural calculation.",model:"Les résultats suggèrent que la structure est stable, sous réserve de la validité des hypothèses de charge.",meaning:"The results suggest stability, subject to the validity of the load assumptions.",analysis:"Avoid claiming more than your evidence supports.",openEnded:true,level:"C1"),
.init(id:"fx05",language:.french,mode:.writing,title:"Synthesize perspectives",explanation:"Compare two defensible positions and explain trade-offs.",question:"Write a nuanced argument about urban mobility and equity.",model:"Si l’efficacité du réseau constitue un objectif essentiel, elle ne saurait justifier l’exclusion des quartiers périphériques.",meaning:"Network efficiency is essential but cannot justify excluding peripheral districts.",analysis:"Distinguish values from empirical claims.",openEnded:true,level:"C2"),
.init(id:"ax01",language:.arabic,mode:.roots,title:"Knowledge family · ع ل م",explanation:"عِلْم means knowledge; عَالِم means scholar; تَعَلَّمَ means he learned; عَلَّمَ means he taught.",question:"Recall the verb meaning he taught.",model:"عَلَّمَ",meaning:"He taught.",analysis:"The doubled middle radical is characteristic of Form II.",level:"A2"),
.init(id:"ax02",language:.arabic,mode:.sentences,title:"Future plans",explanation:"سَـ attached to the present verb indicates future time; غدًا means tomorrow.",question:"Say: I will study tomorrow.",model:"سَأَدْرُسُ غَدًا.",meaning:"I will study tomorrow.",analysis:"سـ + أدرس forms سأدرس.",level:"B1"),
.init(id:"ax03",language:.arabic,mode:.debate,title:"Cause and contrast",explanation:"Use لأنّ to introduce a reason and لكنّ to contrast.",question:"Explain a benefit and drawback of public transport.",model:"النقل العام مهم لأنه يقلل الازدحام، لكنه يحتاج إلى تنظيم جيد.",meaning:"Public transport matters because it reduces congestion, but needs good organization.",analysis:"The attached pronoun ه refers to public transport.",openEnded:true,level:"B2"),
.init(id:"ax04",language:.arabic,mode:.oratory,title:"Qualify a conclusion",explanation:"Distinguish findings from certainty.",question:"Explain why an engineering result needs verification.",model:"تشير النتائج إلى أن التصميم مناسب، ولكن من الضروري التحقق من الفرضيات.",meaning:"The results suggest the design is suitable, but the assumptions must be verified.",analysis:"Separate findings from verification requirements.",openEnded:true,level:"C1"),
.init(id:"ax05",language:.arabic,mode:.writing,title:"Compare perspectives",explanation:"Use من جهة and من جهة أخرى for contrasting considerations.",question:"Write a balanced argument about urban development.",model:"من جهة، يساهم التطوير الحضري في تحسين الخدمات، ومن جهة أخرى، ينبغي مراعاة احتياجات السكان.",meaning:"Urban development improves services, but residents' needs should also be considered.",analysis:"Add evidence and a reasoned conclusion.",openEnded:true,level:"C2"),
.init(id:"ex01",language:.english,mode:.debate,title:"Steelman a counterargument",explanation:"Represent the strongest plausible version of an opposing argument before responding.",question:"Defend and critique a proposal to expand a road.",model:"Expansion may relieve a bottleneck temporarily. However, induced demand and alternative investments must be evaluated.",meaning:"A qualified argument.",analysis:"Separate mechanism, evidence and conclusion.",openEnded:true,level:"C1"),
.init(id:"ex02",language:.english,mode:.oratory,title:"Communicate uncertainty",explanation:"State what is verified and what would change your conclusion.",question:"Brief a project sponsor on an uncertain outcome.",model:"The pilot confirms functionality in our test environment. It does not establish production reliability.",meaning:"An evidence-based briefing.",analysis:"Avoid conflating implementation with validation.",openEnded:true,level:"C2")
]
struct LessonPack: Codable { let version:Int; let lessons:[Lesson] }
struct ImmersionItem: Codable,Identifiable {
    var id=UUID()
    var title:String
    var source:String
    var language:Language
    var excerpt:String
    var meaning:String=""
    var pattern:String=""
    var reconstruction:String=""
    var reflection:String=""
    var date=Date()
}
