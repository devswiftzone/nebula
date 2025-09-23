import Nebula
import Foundation

func runTest(name: String, template: String) async {
    print("\n🧪 Testing: \(name)")
    print("📝 Template:")
    print(template)

    do {
        let rendered = try await MainActor.run {
            return try Nebula.render(template)
        }
        print("✅ Rendered HTML:")
        print(rendered)
    } catch {
        print("❌ Error: \(error)")
    }
    print("─────────────────────────────────────")
}

// Initialize Nebula with example components
await MainActor.run {
    Nebula.initialize()
    print("🚀 Nebula initialized with components")
}

// Test 1: Basic Button Component
await runTest(
    name: "Basic Button",
    template: """
    <Button type="primary" text="Click me"/>
    """
)

// Test 2: Card with content
await runTest(
    name: "Card with HTML content",
    template: """
    <Card title="Mi Tarjeta">
        <p>Este es un párrafo dentro de la card.</p>
        <strong>Texto en negrita</strong>
    </Card>
    """
)

// Test 3: Nested components
await runTest(
    name: "Nested Components",
    template: """
    <Card title="Botones de Ejemplo">
        <Button type="primary">Primario</Button>
        <Button type="secondary">Secundario</Button>
        <Button disabled="true">Deshabilitado</Button>
    </Card>
    """
)

// Test 4: Full page layout
await runTest(
    name: "Complete Page Layout",
    template: """
    <Layout title="Dashboard">
        <h1>Mi Dashboard</h1>

        <Card title="Estadísticas">
            <p>Usuarios activos: <strong>1,234</strong></p>
            <Button type="primary" text="Ver más"/>
        </Card>

        <Card title="Acciones Rápidas">
            <Button type="secondary">Nuevo Usuario</Button>
            <Button type="primary">Generar Reporte</Button>
        </Card>
    </Layout>
    """
)

// Test 5: Self-closing vs regular tags
await runTest(
    name: "Self-closing vs Regular Tags",
    template: """
    <div>
        <Button type="primary" text="Self-closing"/>
        <Button type="secondary">Regular tag content</Button>
    </div>
    """
)

// Test 6: Mixed HTML and components
await runTest(
    name: "Mixed HTML and Components",
    template: """
    <div class="container">
        <h2>Lista de Tareas</h2>
        <ul>
            <li>Tarea 1</li>
            <li>Tarea 2</li>
        </ul>
        <Card title="Acciones">
            <Button type="primary">Agregar Tarea</Button>
            <Button type="secondary">Limpiar Todo</Button>
        </Card>
    </div>
    """
)

print("\n🎉 All tests completed!")