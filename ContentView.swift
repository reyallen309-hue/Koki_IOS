import SwiftUI
import UniformTypeIdentifiers

@main
struct KokiIOSApp: App {
    var body: some Scene {
        WindowGroup {
            MainTabView()
                .preferredColorScheme(.dark)
        }
    }
}

struct PaqueteItem: Identifiable, Hashable {
    let id = UUID()
    let url: URL
    var nombre: String { url.lastPathComponent }
    var estaActivo: Bool = false
}

struct MainTabView: View {
    @State private var tabSeleccionada = 0
    @State private var paquetes: [PaqueteItem] = []
    @State private var mostrandoImportador = false
    @State private var estadoLog = "Esperando acción..."
    
    let docsURL = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]

    var body: some View {
        TabView(selection: $tabSeleccionada) {
            InicioView(
                paquetes: $paquetes,
                mostrandoImportador: $mostrandoImportador,
                estadoLog: $estadoLog,
                alBorrar: borrarPaquete
            )
            .tabItem { Label("Inicio", systemImage: "house.fill") }
            .tag(0)

            InstaladosView(
                paquetes: $paquetes,
                estadoLog: $estadoLog
            )
            .tabItem { Label("Instalados", systemImage: "shippingbox.fill") }
            .tag(1)

            ArchivosView(
                paquetes: $paquetes,
                mostrandoImportador: $mostrandoImportador
            )
            .tabItem { Label("Archivos", systemImage: "folder.fill") }
            .tag(2)
        }
        .tint(.red)
        .onAppear(perform: cargarPaquetes)
        .sheet(isPresented: $mostrandoImportador) {
            SelectorNativoArchivos { urls in
                importarArchivos(urls)
            }
        }
    }

    func cargarPaquetes() {
        let urls = (try? FileManager.default.contentsOfDirectory(at: docsURL, includingPropertiesForKeys: nil)) ?? []
        paquetes = urls.map { PaqueteItem(url: $0, estaActivo: false) }
    }

    func importarArchivos(_ urls: [URL]) {
        var copiados = 0
        for url in urls {
            let acceso = url.startAccessingSecurityScopedResource()
            defer { if acceso { url.stopAccessingSecurityScopedResource() } }
            let destino = docsURL.appendingPathComponent(url.lastPathComponent)
            try? FileManager.default.removeItem(at: destino)
            if (try? FileManager.default.copyItem(at: url, to: destino)) != nil {
                copiados += 1
            }
        }
        cargarPaquetes()
        estadoLog = copiados > 0 ? "[OK] \(copiados) paquete(s) importado(s)." : "[!] Error al importar."
    }

    func borrarPaquete(at offsets: IndexSet) {
        for index in offsets {
            try? FileManager.default.removeItem(at: paquetes[index].url)
        }
        cargarPaquetes()
    }
}

struct InicioView: View {
    @Binding var paquetes: [PaqueteItem]
    @Binding var mostrandoImportador: Bool
    @Binding var estadoLog: String
    var alBorrar: (IndexSet) -> Void
    
    let versionSistema = UIDevice.current.systemVersion

    var tieneJailbreak: Bool {
        let rutasJB = ["/Applications/Cydia.app", "/var/jb", "/usr/sbin/sshd", "/bin/bash"]
        return rutasJB.contains { FileManager.default.fileExists(atPath: $0) }
    }

    var motorRecomendado: String {
        let partes = versionSistema.split(separator: ".").compactMap { Int($0) }
        guard partes.count >= 2 else { return "Estándar" }
        if tieneJailbreak { return "Root / Jailbreak" }
        if partes[0] == 16 {
            if partes[1] <= 1 { return "MacDirtyCow (16.0 - 16.1.2)" }
            if partes[1] <= 6 { return "KFD Kernel (16.2 - 16.6.1)" }
            return "iOS 16.7+ (Sandbox / Palera1n)"
        }
        return "iOS \(partes[0])+ (Sparse / Sandbox)"
    }

    var body: some View {
        NavigationView {
            VStack(spacing: 16) {
                VStack(spacing: 10) {
                    HStack {
                        Image(systemName: "k.circle.fill")
                            .font(.title2)
                            .foregroundColor(.red)
                        Text("KOKI IOS")
                            .font(.title2.bold())
                        Spacer()
                        Text("iOS \(versionSistema)")
                            .font(.caption.bold())
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .background(Color.green.opacity(0.25))
                            .foregroundColor(.green)
                            .cornerRadius(8)
                    }
                    Divider()
                    HStack {
                        Text("Motor detectado:")
                            .font(.caption)
                            .foregroundColor(.secondary)
                        Spacer()
                        Text(motorRecomendado)
                            .font(.caption.monospaced())
                            .foregroundColor(.green)
                    }
                }
                .padding()
                .background(Color(UIColor.secondarySystemBackground))
                .cornerRadius(16)
                .padding(.horizontal)

                List {
                    Section(header: Text("Paquetes .3105 Importados")) {
                        if paquetes.isEmpty {
                            Text("Toca el botón rojo para importar un archivo .3105")
                                .foregroundColor(.secondary)
                                .font(.subheadline)
                        } else {
                            ForEach($paquetes) { $paquete in
                                NavigationLink(destination: DetallePaqueteView(paquete: $paquete, estadoLog: $estadoLog)) {
                                    HStack {
                                        Image(systemName: "shippingbox.fill")
                                            .foregroundColor(.red)
                                        VStack(alignment: .leading) {
                                            Text(paquete.nombre)
                                                .font(.body)
                                                .lineLimit(1)
                                            Text(paquete.estaActivo ? "Parche Activo" : "Listo para aplicar")
                                                .font(.caption2)
                                                .foregroundColor(paquete.estaActivo ? .green : .secondary)
                                        }
                                    }
                                }
                            }
                            .onDelete(perform: alBorrar)
                        }
                    }

                    Section(header: Text("Consola")) {
                        Text(estadoLog)
                            .font(.caption.monospaced())
                            .foregroundColor(.green)
                    }
                }
                .listStyle(.insetGrouped)

                Button(action: { mostrandoImportador = true }) {
                    HStack {
                        Image(systemName: "plus.circle.fill")
                        Text("Importar Paquete .3105")
                            .bold()
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
                }
                .buttonStyle(.borderedProminent)
                .tint(.red)
                .padding(.horizontal)
                .padding(.bottom, 10)
            }
            .navigationBarHidden(true)
        }
        .navigationViewStyle(.stack)
    }
}

struct DetallePaqueteView: View {
    @Binding var paquete: PaqueteItem
    @Binding var estadoLog: String
    @State private var mostrandoExportar = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                Text(paquete.nombre)
                    .font(.title2.bold())
                    .padding(.horizontal)

                VStack(alignment: .leading, spacing: 8) {
                    Text("Información del Parche")
                        .font(.subheadline.bold())
                        .foregroundColor(.secondary)
                        .padding(.horizontal)

                    VStack(spacing: 0) {
                        HStack {
                            Text("Privacidad")
                            Spacer()
                            HStack(spacing: 6) {
                                Image(systemName: "eye")
                                Text("Público")
                            }
                            .foregroundColor(.secondary)
                        }
                        .padding()

                        Divider().padding(.leading)

                        HStack {
                            Text("Contraseña")
                            Spacer()
                            HStack(spacing: 6) {
                                Image(systemName: "lock.open")
                                Text("Sin contraseña")
                            }
                            .foregroundColor(.secondary)
                        }
                        .padding()
                    }
                    .background(Color(UIColor.secondarySystemBackground))
                    .cornerRadius(14)
                    .padding(.horizontal)
                }

                VStack(alignment: .leading, spacing: 8) {
                    VStack(spacing: 0) {
                        Button(action: {
                            paquete.estaActivo.toggle()
                            estadoLog = paquete.estaActivo
                                ? "[OK] Parche \(paquete.nombre) activado."
                                : "[*] Parche \(paquete.nombre) restaurado."
                        }) {
                            HStack(spacing: 12) {
