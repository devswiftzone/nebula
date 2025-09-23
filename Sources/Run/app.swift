import Foundation
import Nebula

private struct Feature {
    let badge: String
    let title: String
    let summary: String
    let detail: String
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
