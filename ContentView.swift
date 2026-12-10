import SwiftUI
import UniformTypeIdentifiers

@main
struct KokiIOSApp: App {
    var body: some Scene {
        WindowGroup { MainTabView().preferredColorScheme(.dark) }
    }
}

struct PaqueteItem: Identifiable, Hashable {
    let id = UUID()
    let url: URL
    var nombre: String { url.lastPathComponent }
    var estaActivo: Bool = false
}

struct MainTabView: View {
    @State private var tab = 0
    @State private var paquetes: [PaqueteItem] = []
    @State private var importando = false
    @State private var log = "Esperando acción..."
    let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]

    var body: some View {
        TabView(selection: $tab) {
            InicioView(paquetes: $paquetes, importando: $importando, log: $log, alBorrar: borrar)
                .tabItem { Label("Inicio", systemImage: "house.fill") }.tag(0)
            InstaladosView(paquetes: $paquetes, log: $log)
                .tabItem { Label("Instalados", systemImage: "shippingbox.fill") }.tag(1)
            ArchivosView(paquetes: $paquetes, importando: $importando)
                .tabItem { Label("Archivos", systemImage: "folder.fill") }.tag(2)
        }
        .tint(.red).onAppear(perform: cargar)
        .sheet(isPresented: $importando) { SelectorArchivos { importar($0) } }
    }

    func cargar() {
        let urls = (try? FileManager.default.contentsOfDirectory(at: docs, includingPropertiesForKeys: nil)) ?? []
        paquetes = urls.map { PaqueteItem(url: $0) }
    }

    func importar(_ urls: [URL]) {
        for url in urls {
            let ok = url.startAccessingSecurityScopedResource()
            defer { if ok { url.stopAccessingSecurityScopedResource() } }
            let dest = docs.appendingPathComponent(url.lastPathComponent)
            try? FileManager.default.removeItem(at: dest)
            try? FileManager.default.copyItem(at: url, to: dest)
        }
        cargar()
        log = "[OK] \(urls.count) paquete(s) importado(s)."
    }

    func borrar(at offsets: IndexSet) {
        offsets.forEach { try? FileManager.default.removeItem(at: paquetes[$0].url) }
        cargar()
    }
}

struct InicioView: View {
    @Binding var paquetes: [PaqueteItem]
    @Binding var importando: Bool
    @Binding var log: String
    var alBorrar: (IndexSet) -> Void
    let ver = UIDevice.current.systemVersion

    var motor: String {
        let p = ver.split(separator: ".").compactMap { Int($0) }
        if ["/Applications/Cydia.app", "/var/jb"].contains(where: { FileManager.default.fileExists(atPath: $0) }) { return "Root / Jailbreak" }
        if p.count >= 2 && p[0] == 16 { return p[1] <= 1 ? "MacDirtyCow" : (p[1] <= 6 ? "KFD Kernel" : "iOS 16.7+ (Palera1n)") }
        return "iOS \(p.first ?? 16)+ (Sparse)"
    }

    var body: some View {
        NavigationView {
            VStack(spacing: 14) {
                VStack(spacing: 8) {
                    HStack {
                        Image(systemName: "k.circle.fill").font(.title2).foregroundColor(.red)
                        Text("KOKI IOS").font(.title2.bold())
                        Spacer()
                        Text("iOS \(ver)").font(.caption.bold()).padding(.horizontal, 10).padding(.vertical, 5)
                            .background(Color.green.opacity(0.25)).foregroundColor(.green).cornerRadius(8)
                    }
                    Divider()
                    HStack {
                        Text("Motor:").font(.caption).foregroundColor(.secondary); Spacer()
                        Text(motor).font(.caption.monospaced()).foregroundColor(.green)
                    }
                }.padding().background(Color(UIColor.secondarySystemBackground)).cornerRadius(16).padding(.horizontal)

                List {
                    Section(header: Text("Paquetes .3105")) {
                        if paquetes.isEmpty {
                            Text("Toca el botón rojo para importar un .3105").foregroundColor(.secondary).font(.subheadline)
                        } else {
                            ForEach($paquetes) { $item in
                                NavigationLink(destination: DetalleView(paquete: $item, log: $log)) {
                                    HStack {
                                        Image(systemName: "shippingbox.fill").foregroundColor(.red)
                                        VStack(alignment: .leading) {
                                            Text(item.nombre).lineLimit(1)
                                            Text(item.estaActivo ? "Activo" : "Listo").font(.caption2).foregroundColor(item.estaActivo ? .green : .secondary)
                                        }
                                    }
                                }
                            }.onDelete(perform: alBorrar)
                        }
                    }
                    Section(header: Text("Consola")) { Text(log).font(.caption.monospaced()).foregroundColor(.green) }
                }.listStyle(.insetGrouped)

                Button(action: { importando = true }) {
                    Label("Importar Paquete .3105", systemImage: "plus.circle.fill").bold().frame(maxWidth: .infinity).padding(.vertical, 8)
                }.buttonStyle(.borderedProminent).tint(.red).padding(.horizontal).padding(.bottom, 8)
            }.navigationBarHidden(true)
        }.navigationViewStyle(.stack)
    }
}

struct DetalleView: View {
    @Binding var paquete: PaqueteItem
    @Binding var log: String
    @State private var exportando = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                Text(paquete.nombre).font(.title2.bold()).padding(.horizontal)
                Text("Información del Parche").font(.subheadline.bold()).foregroundColor(.secondary).padding(.horizontal)
                VStack(spacing: 0) {
                    HStack { Text("Privacidad"); Spacer(); Label("Público", systemImage: "eye").foregroundColor(.secondary) }.padding()
                    Divider().padding(.leading)
                    HStack { Text("Contraseña"); Spacer(); Label("Sin contraseña", systemImage: "lock.open").foregroundColor(.secondary) }.padding()
                }.background(Color(UIColor.secondarySystemBackground)).cornerRadius(14).padding(.horizontal)

                VStack(spacing: 0) {
                    Button(action: {
                        paquete.estaActivo.toggle()
                        log = paquete.estaActivo ? "[OK] \(paquete.nombre) aplicado." : "[*] \(paquete.nombre) restaurado."
                    }) {
                        HStack(spacing: 12) {
                            Image(systemName: paquete.estaActivo ? "checkmark.shield.fill" : "shield.fill").foregroundColor(.red).font(.title3)
                            Text(paquete.estaActivo ? "Parche Aplicado" : "Aplicar Parche").foregroundColor(.primary).bold(); Spacer()
                        }.padding()
                    }
                    Divider().padding(.leading)
                    Button(action: { exportando = true }) {
                        HStack(spacing: 12) {
                            Image(systemName: "square.and.arrow.up").foregroundColor(.red).font(.title3)
                            Text("Exportar .3105").foregroundColor(.primary).bold(); Spacer()
                        }.padding()
                    }
                }.background(Color(UIColor.secondarySystemBackground)).cornerRadius(14).padding(.horizontal)

                Text(paquete.estaActivo ? "La aplicación está bloqueada mientras este parche esté activo. Cierra las apps objetivo antes de restaurar archivos." : "Toca Aplicar Parche para activar o Exportar .3105 para compartir.")
                    .font(.caption).foregroundColor(.secondary).padding(.horizontal)
            }.padding(.top, 10)
        }
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $exportando) { CompartirSheet(items: [paquete.url]) }
    }
}

struct InstaladosView: View {
    @Binding var paquetes: [PaqueteItem]
    @Binding var log: String
    var body: some View {
        NavigationView {
            List {
                ForEach($paquetes) { $p in
                    if p.estaActivo {
                        NavigationLink(destination: DetalleView(paquete: $p, log: $log)) {
                            Label(p.nombre, systemImage: "checkmark.shield.fill").foregroundColor(.red)
                        }
                    }
                }
            }.navigationTitle("Instalados")
        }.navigationViewStyle(.stack)
    }
}

struct ArchivosView: View {
    @Binding var paquetes: [PaqueteItem]
    @Binding var importando: Bool
    var body: some View {
        NavigationView {
            List(paquetes) { Label($0.nombre, systemImage: "doc.fill").foregroundColor(.red) }
                .navigationTitle("Archivos")
                .toolbar { Button(action: { importando = true }) { Image(systemName: "plus") } }
        }.navigationViewStyle(.stack)
    }
}

struct SelectorArchivos: UIViewControllerRepresentable {
    var alElegir: ([URL]) -> Void
    func makeUIViewController(context: Context) -> UIDocumentPickerViewController {
        let p = UIDocumentPickerViewController(forOpeningContentTypes: [.data, .content, .item], asCopy: true)
        p.allowsMultipleSelection = true; p.delegate = context.coordinator; return p
    }
    func updateUIViewController(_ uiViewController: UIDocumentPickerViewController, context: Context) {}
    func makeCoordinator() -> Coordinator { Coordinator(self) }
    class Coordinator: NSObject, UIDocumentPickerDelegate {
        let parent: SelectorArchivos
        init(_ parent: SelectorArchivos) { self.parent = parent }
        func documentPicker(_ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]) { parent.alElegir(urls) }
    }
}

struct CompartirSheet: UIViewControllerRepresentable {
    var items: [Any]
