import SwiftUI
import UniformTypeIdentifiers

@main
struct KokiIOSApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
                .preferredColorScheme(.dark)
        }
    }
}

struct ContentView: View {
    @State private var idioma = "ES"
    @State private var paquetes: [URL] = []
    @State private var mostrandoImportador = false
    @State private var estadoLog = "Esperando acción..."
    
    let versionSistema = UIDevice.current.systemVersion
    let docsURL = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]

    var esVersionCompatible: Bool {
        let partes = versionSistema.split(separator: ".").compactMap { Int($0) }
        guard partes.count >= 2, partes[0] == 16 else { return false }
        if partes[1] < 6 { return true }
        if partes[1] == 6 {
            let parche = partes.count >= 3 ? partes[2] : 0
            return parche <= 1
        }
        return false
    }

    var motorRecomendado: String {
        let partes = versionSistema.split(separator: ".").compactMap { Int($0) }
        guard partes.count >= 2, partes[0] == 16 else { return "Ninguno" }
        if partes[1] <= 1 { return "MacDirtyCow (16.0 - 16.1.2)" }
        if partes[1] <= 6 { return "KFD Kernel (16.2 - 16.6.1)" }
        return "Parcheado (16.7+)"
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
                            .background(esVersionCompatible ? Color.green.opacity(0.25) : Color.red.opacity(0.25))
                            .foregroundColor(esVersionCompatible ? .green : .red)
                            .cornerRadius(8)
                    }

                    Divider()

                    HStack {
                        Text(idioma == "ES" ? "Motor detectado:" : "Detected engine:")
                            .font(.caption)
                            .foregroundColor(.secondary)
                        Spacer()
                        Text(motorRecomendado)
                            .font(.caption.monospaced())
                            .foregroundColor(.red)
                    }
                }
                .padding()
                .background(Color(UIColor.secondarySystemBackground))
                .cornerRadius(16)
                .padding(.horizontal)

                List {
                    Section(header: Text(idioma == "ES" ? "Paquetes / Archivos" : "Packages / Files")) {
                        if paquetes.isEmpty {
                            Text(idioma == "ES" ? "Importa un archivo para comenzar" : "Import a file to begin")
                                .foregroundColor(.secondary)
                                .font(.subheadline)
                        } else {
                            ForEach(paquetes, id: \.self) { url in
                                HStack {
                                    Image(systemName: "shippingbox.fill")
                                        .foregroundColor(.red)
                                    Text(url.lastPathComponent)
                                        .lineLimit(1)
                                    Spacer()
                                    Button(idioma == "ES" ? "Aplicar" : "Apply") {
                                        ejecutarParche(archivo: url)
                                    }
                                    .buttonStyle(.borderedProminent)
                                    .tint(.red)
                                    .controlSize(.small)
                                }
                            }
                            .onDelete(perform: borrarPaquete)
                        }
                    }

                    Section(header: Text("Consola")) {
                        Text(estadoLog)
                            .font(.caption.monospaced())
                            .foregroundColor(.green)
                    }
                }
                .listStyle(.insetGrouped)

                VStack(spacing: 10) {
                    Button(action: { mostrandoImportador = true }) {
                        HStack {
                            Image(systemName: "plus.circle.fill")
                            Text(idioma == "ES" ? "Importar Paquete" : "Import Package")
                                .bold()
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 6)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(.red)

                    Picker("Idioma", selection: $idioma) {
                        Text("Español").tag("ES")
                        Text("English").tag("EN")
                    }
                    .pickerStyle(.segmented)
                }
                .padding(.horizontal)
                .padding(.bottom, 10)
            }
            .navigationBarHidden(true)
            .onAppear(perform: cargarPaquetes)
            .fileImporter(
                isPresented: $mostrandoImportador,
                allowedContentTypes: [.item],
                allowsMultipleSelection: true
            ) { res in
                importarArchivos(res)
            }
        }
        .navigationViewStyle(.stack)
    }

    func cargarPaquetes() {
        paquetes = (try? FileManager.default.contentsOfDirectory(at: docsURL, includingPropertiesForKeys: nil)) ?? []
    }

    func importarArchivos(_ resultado: Result<[URL], Error>) {
        if case .success(let urls) = resultado {
            for url in urls {
                guard url.startAccessingSecurityScopedResource() else { continue }
                defer { url.stopAccessingSecurityScopedResource() }
                let destino = docsURL.appendingPathComponent(url.lastPathComponent)
                try? FileManager.default.removeItem(at: destino)
                try? FileManager.default.copyItem(at: url, to: destino)
            }
            cargarPaquetes()
            estadoLog = "[OK] Paquetes cargados."
        }
    }

    func borrarPaquete(at offsets: IndexSet) {
        for index in offsets {
            try? FileManager.default.removeItem(at: paquetes[index])
        }
        cargarPaquetes()
    }

    func ejecutarParche(archivo: URL) {
        estadoLog = "[*] Iniciando \(motorRecomendado) para \(archivo.lastPathComponent)..."
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
            estadoLog = "[!] Interfaz lista. Enlaza libkfd o MacDirtyCow en Xcode."
        }
    }
}
