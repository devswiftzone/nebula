# ``NebulaUI``

Lay out and style pages with SwiftUI-like views and modifiers, and run server
code from browser events.

## Overview

NebulaUI adds stacks, colors, view modifiers and controls to Nebula. They write inline
styles, so a page needs no CSS framework and no build step:

```swift
import NebulaUI

struct ProfileCard: HTML {
    var name: String

    var body: some HTML {
        HStack(spacing: 12) {
            Image("/avatar.png", alt: "").frame(width: 48, height: 48).cornerRadius(24)
            VStack(alignment: .leading, spacing: 2) {
                Span(name).font(.headline)
                Span("Online").font(.caption).foregroundStyle(.green)
            }
            Spacer()
            Button("Follow")
                .padding(.horizontal, 12)
                .background(.blue)
                .foregroundStyle(.white)
                .cornerRadius(8)
                .hoverStyle { $0.background(.indigo) }
                .onClick(follow, name)
        }
        .padding()
    }
}
```

`.hoverStyle` changes the style on hover, with a CSS rule. `.onClick` and
the other event modifiers run a server action, which usually sends the new HTML
to every open page through a live region. Put `UIStyles` once in the page's
`<head>`, next to `NebulaScripts`.

NebulaUI re-exports Nebula, so one import is enough. It works with any Nebula
element, and mixes with CSS classes such as Tailwind's.

## Topics

### Essentials

- <doc:Layout>
- <doc:Styling>
- <doc:ConditionalStyles>
- <doc:ClientState>
- <doc:ModalsAndNavigation>
- <doc:Lists>
- <doc:GroupedForms>
- <doc:Interactions>
- <doc:Controls>
- <doc:Shapes>

### Shapes and gradients

- ``Rectangle``
- ``RoundedRectangle``
- ``Circle``
- ``Ellipse``
- ``Capsule``
- ``UIShape``
- ``LinearGradient``
- ``RadialGradient``
- ``AngularGradient``
- ``Gradient``
- ``UIGradient``
- ``Material``
- ``UnitPoint``
- ``Angle``
- ``ContentMode``

### Controls

- ``Toggle``
- ``Slider``
- ``Stepper``
- ``Picker``
- ``PickerOption``
- ``PickerStyle``
- ``ProgressView``
- ``DisclosureGroup``
- ``Menu``
- ``ButtonStyle``
- ``TextFieldStyle``

### Layout

- ``VStack``
- ``HStack``
- ``ZStack``
- ``Spacer``
- ``Divider``
- ``Image``
- ``LazyVGrid``
- ``LazyHGrid``
- ``GridItem``
- ``Grid``
- ``GridRow``
- ``ScrollView``
- ``Axis``
- ``EdgeInsets``
- ``UIStyles``
- ``UIContainer``

### Text and accessibility

- ``IconLabel``
- ``LabelStyle``
- ``TextCase``
- ``TextSelectability``
- ``AccessibilityTraits``

### Values

- ``Length``
- ``Edge``
- ``HorizontalAlignment``
- ``VerticalAlignment``
- ``Alignment``
- ``TextAlignment``
- ``Color``
- ``Font``

### Client state and animation

- ``ClientValue``
- ``ClientCondition``
- ``TabView``
- ``Tab``
- ``TabBuilder``
- ``Transition``
- ``Animation``

### Modals and navigation

- ``ModalPresentation``
- ``AlertContent``
- ``ButtonRole``
- ``NavigationStack``
- ``NavigationLink``

### Lists

- ``List``
- ``ListStyle``
- ``ListBuilder``
- ``ListItem``
- ``SectionContent``
- ``ListRow``
- ``Visibility``
- ``LabeledContent``
- ``Badged``
- ``ContentUnavailableView``
- ``SearchField``
- ``FormStyle``

### Conditional styles and dark mode

- ``StyleCondition``
- ``ColorScheme``

### Styles and events

- ``UIStyle``
- ``UIEvent``
