# ``NebulaIcons``

Draw Lucide's icons inline, with only the icons your app uses.

## Overview

NebulaIcons draws icons from Lucide (https://lucide.dev) as inline SVG, in the
color and at the size of the text around them:

```swift
import NebulaIcons

Button { IconLabel("Settings", icon: .settings) }
Button { Icon(.trash2, label: "Delete") }
Icon(.heart).size(24).foregroundStyle(.pink)
```

### Getting the icons

The module holds no icons. A command finds the icons your code uses, downloads
those from Lucide, and writes them to `NebulaIcons.generated.swift` in your
target:

```sh
swift package --allow-network-connections all:443 \
  --allow-writing-to-package-directory nebula-icons
```

Commit the generated file. Builds then need no network, and the binary holds
only your icons. When you use another icon, the compiler says the name does not
exist until you run the command again; it also removes the icons you no longer use.

Icon names are Lucide's in camel case: `arrow-up-right` is `.arrowUpRight`, and
`trash-2` is `.trash2`. Find them at https://lucide.dev/icons. The command finds
names in `Icon(.name)`, `icon: .name`, `Icon.Name.name` and values typed
`Icon.Name`; name others with `--icon name` or a `// nebula-icons: a, b` comment.
Other options are `--target <name>` and `--lucide-version <version>`; the version
in the generated file is kept until you change it.

The command keeps only shapes and their geometry from each SVG it downloads,
and refuses an icon with anything else. The generated file holds Lucide's license
(ISC, with MIT for the icons that come from Feather).

### Accessibility

Screen readers skip an icon, which is decoration next to text. Give an icon that
stands alone, such as in an icon button, a `label`.

### Icons of your own

Add an ``Icon/Name`` for any 24 by 24 icon drawn with lines:

```swift
extension Icon.Name {
    static let logo = Icon.Name("logo", svg: #"<path d="M4 12h16"/>"#)
}
```

## Topics

- ``Icon``
- ``SVGTag``
