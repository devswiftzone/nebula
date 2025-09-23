import Foundation
import Nebula

private struct Feature {
    let badge: String
    let title: String
    let summary: String
    let detail: String
}

private struct FeatureCard: NebulaView {
    let feature: Feature

    public var body: some NebulaView {
        Card(classes: ["bg-background/60", "backdrop-blur"]) {
            CardHeader {
                Badge(feature.badge, variant: .outline)
                CardTitle(feature.title)
                CardDescription(feature.summary)
            }
            CardContent {
                Paragraph(feature.detail, style: .muted)
            }
        }
    }
}

private struct LandingPageView: NebulaView {
    let features: [Feature]

    public var body: some NebulaView {
        Document(title: "Nebula DSL") {
            RawHTML("<link rel=\"preconnect\" href=\"https://fonts.bunny.net\">")
            RawHTML("<link href=\"https://fonts.bunny.net/css?family=figtree:400,500,600,700\" rel=\"stylesheet\">")
            RawHTML("<style>body{font-family:'Figtree',system-ui,-apple-system,sans-serif;}</style>")
        } body: {
            Container(width: .fourXl) {
                Hero(eyebrow: "Nebula", title: "Construye landing pages en Swift", description: "Combina result builders, componentes tipo shadcn y utilidades Tailwind para generar HTML listo en segundos.") {
                    Button("Documentacion", variant: .primary, href: "https://example.com/docs")
                    Button("Ver en GitHub", variant: .ghost, href: "https://github.com/tu-org/nebula")
                }

                Section(style: .subtle, classes: ["mt-20", "p-10", "sm:p-12"]) {
                    VStack(spacing: .lg) {
                        Heading("Por que Nebula", level: .h2)
                        Paragraph("Unifica tu flujo de trabajo: define vistas en Swift y publica HTML optimizado sin toolchains separados.", style: .lead)

                        Grid(columns: min(3, max(1, features.count)), spacing: .lg) {
                            for feature in features {
                                FeatureCard(feature: feature)
                            }
                        }
                    }
                }

                Section(style: .emphasized, classes: ["mt-24", "p-10", "sm:p-12", "text-center"]) {
                    VStack(alignment: .center, spacing: .sm) {
                        Heading("Listo para lanzar?", level: .h3)
                        Paragraph("Ejecuta swift run y obten un index.html generado con tu landing page.", style: .muted, classes: ["max-w-2xl", "mx-auto"])
                        HStack(distribution: .center, spacing: .sm) {
                            Button("Generar ahora", variant: .outline, href: "#")
                            Button("Personalizar plantilla", variant: .ghost, href: "https://example.com/templates")
                        }
                    }
                }
            }
        }
    }
}

@main
struct NebulaCLI {
    static func main() throws {
        let features: [Feature] = [
            Feature(
                badge: "Render",
                title: "Swift a HTML",
                summary: "DSL declarativo inspirado en SwiftUI.",
                detail: "Describe la UI con componentes Nebula y transpila a HTML listo para produccion usando utilidades Tailwind."
            ),
            Feature(
                badge: "Tailwind",
                title: "Estilos utilitarios",
                summary: "Clases consistentes listas para usar.",
                detail: "Cada componente aplica combinaciones shadcn recomendadas para mantener una apariencia uniforme."
            ),
            Feature(
                badge: "Componentes",
                title: "Composicion flexible",
                summary: "Layouts, botones, badges y mas.",
                detail: "Combina stacks, grids y tarjetas para construir secciones completas con condicionales y bucles en Swift."
            )
        ]

        
    }
}
