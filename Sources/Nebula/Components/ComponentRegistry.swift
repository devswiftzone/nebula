//
//  ComponentRegistry.swift
//  Nebula
//
//  Created by Asiel Cabrera on 9/23/25.
//


@MainActor
public struct ComponentRegistry {
    private static var components: [String: Component.Type] = [:]

    public static func register<T: Component>(_ componentType: T.Type) {
        let instance = componentType.init()
        components[instance.name] = componentType
    }

    public static func component(named name: String) -> Component.Type? {
        return components[name]
    }

    public static func allComponents() -> [String] {
        return Array(components.keys)
    }

    public static func autoDiscover() {
        // This would scan for components in the project
        // For now, we'll rely on manual registration
    }
}
