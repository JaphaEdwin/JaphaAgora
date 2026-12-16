import SwiftUI
import UniformTypeIdentifiers
struct BackupView:View {
    @EnvironmentObject var studio:Studio
    @State private var importing=false
    @State private var status=""
    @State private var exported:URL?
    var body:some View{
        Form{
            Text("Export a portable copy of learning records, imported lessons, immersion notes and personal vocabulary. Audio recordings must be exported separately from Library. Restore merges records, rather than replacing existing learning history.").font(.caption)
            Button("Prepare backup"){do{exported=try studio.exportLearning();status="Backup prepared."}catch{status=error.localizedDescription}}.disabled(studio.recording || studio.processing)
            if let exported{ShareLink(item:exported){Label("Save backup to Files",systemImage:"square.and.arrow.up")}}
            Button("Import and merge backup"){importing=true}.disabled(studio.recording || studio.processing)
            Text(status)
        }.navigationTitle("Learning backup").fileImporter(isPresented:$importing,allowedContentTypes:[.json]){result in
            do{let u=try result.get();let access=u.startAccessingSecurityScopedResource();defer{if access{u.stopAccessingSecurityScopedResource()}};guard (try u.resourceValues(forKeys:[.fileSizeKey]).fileSize ?? 0)<=10_000_000 else{throw LocalError.failure("Backup exceeds 10 MB.")};try studio.mergeLearning(Data(contentsOf:u));status="Backup merged. Audio files are not included."}catch{status=error.localizedDescription}
        }
    }
}
struct LearningBackup:Codable {
    let version:Int
    let progress:ProgressData
    let packs:[Lesson]
    let immersion:[ImmersionItem]
    let words:[PersonalWord]
    let darija:String
}
