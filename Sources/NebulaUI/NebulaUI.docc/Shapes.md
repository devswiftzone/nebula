# Shapes, gradients and layers

Draw shapes, fill them with gradients, and layer views over each other.

## Shapes

``Rectangle``, ``RoundedRectangle``, ``Circle``, ``Ellipse`` and ``Capsule`` are
views. Like a ``Color``, a shape fills the space it is given, so give it a
`frame`. It is drawn in the text color until you fill or stroke it:

```swift
HStack {
    Circle().fill(.green).frame(width: 12, height: 12)
    Capsule().stroke(.blue, lineWidth: 2).frame(width: 60, height: 24)
    RoundedRectangle(cornerRadius: 8)
        .fill(LinearGradient(colors: [.indigo, .pink], startPoint: .leading, endPoint: .trailing))
        .frame(width: 80, height: 40)
}
```

`clipShape(_:)` cuts any view to a shape, and `clipped()` cuts off what goes past
its frame:

```swift
Image("/avatar.png", alt: "Ada").frame(width: 48, height: 48).clipShape(Circle())
```

## Gradients and materials

``LinearGradient``, ``RadialGradient`` and ``AngularGradient`` take colors, or
``Gradient/Stop``s at chosen points, and work with `background`, a shape's
`fill`, and `foregroundStyle`, which paints text:

```swift
H1("Nebula").foregroundStyle(LinearGradient(colors: [.purple, .orange], startPoint: .leading, endPoint: .trailing))
```

A ``Material`` is a frosted background that blurs what is behind it:
`.background(.ultraThinMaterial)`.

## Layers

`overlay(alignment:content:)` layers views in front of a view, and
`background(alignment:content:)` behind it. The layer takes the view's size, and
its content is placed by the alignment:

```swift
Image("/avatar.png", alt: "Ada")
    .frame(width: 64, height: 64)
    .clipShape(Circle())
    .overlay(alignment: .bottomTrailing) {
        Circle().fill(.green).frame(width: 14, height: 14)
    }

Span("Sale").padding(8).background { Capsule().fill(.red) }
```

Layers are built on ``ZStack``, so they need ``UIStyles`` in the page's `<head>`.
Clicks pass through an overlay's empty space to the view below.

## Effects

`rotationEffect(_:)` rotates a view by an ``Angle``. `blur(radius:)`,
`grayscale(_:)`, `saturation(_:)`, `brightness(_:)` and `contrast(_:)` filter it,
and add up when chained. `zIndex(_:)` orders views that overlap, and
`aspectRatio(_:contentMode:)` keeps a view's shape.
