//
//  Component.swift
//  Nebula
//
//  Created by Asiel Cabrera on 9/23/25.
//


import Foundation

public protocol Component: AnyObject {
    var name: String { get }
    init()
    func render(props: [String: Any]) -> String
}
