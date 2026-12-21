# Default theme behaviour (generated from assets/haxeui-core/styles by tools/docs/gen_docs.py)

One line per rule: `selector { property: value; ... }`. `:hover :down :active :disabled :selected :node-selected :expanded`... are the states.
Variables like `$normal-border-color` come from the theme (`default` / `dark`, see the Theme variables section). Override any rule in your
own CSS (later rules win; equal specificity = last wins). Components and their style names are in the explorer examples (docs/EXAMPLES.md).

## Default theme

### accordion
```css
.accordion { border: 1px solid $normal-border-color; spacing: 0; padding: 1px; padding-bottom: 0px }
.accordion-button { border-radius: 0; border: 0px solid $normal-border-color; width: 100%; text-align: left; icon: $arrow-right-square; icon-position: left; border: none; border-color: $normal-border-color; border-bottom-width: 1px; padding: 6px; background-color: $solid-background-color }
.accordion-button:hover { background-color: $solid-background-color-hover }
.accordion-button:down { icon: $arrow-down-square }
.accordion-page { width: 100%; width: 100%; border-color: $normal-border-color; border-bottom-width: 1px; opacity: 1; padding: 5px }
.accordion-page:expanded { animation: accordionAnimateExpand 0.3s ease 0s 1 }
.accordion-page:collapsed { animation: accordionAnimateCollpase 0.3s ease 0s 1 }
0% { opacity: 0; height: 0% }
100% { opacity: 1; height: 100% }
0% { opacity: 1; height: 100% }
100% { opacity: 0; height: 0% }
.accordion-page .scrollview { border: none; padding-top: 0; padding-right: 0; padding-left: 0; padding-bottom: 0 }
```

### buttons
```css
.button { background: $normal-background-color-start $normal-background-color-end vertical; color: $normal-text-color; border: $normal-border-size solid $normal-border-color; border-radius: $normal-border-radius; padding: 6px 14px; cursor: pointer; width: auto; height: auto; spacing: 5px 5px; text-align: center }
.button:hover { background: $hover-background-color-start $hover-background-color-end vertical; color: $hover-text-color; border: $normal-border-size solid $hover-border-color }
.button:down { background-color: $down-background-color-start; color: $hover-text-color; border-color: $hover-border-color; filter: $normal-inner-shadow }
.button.emphasized { background: #ecf2f9 #d9e5f2; border-color: #b4cbe4; color: #407dbf; __border: 2px solid $accent-color; __border-radius: 3px }
.button.emphasized:hover { background: #d9e5f2 #b4cbe4; border-color: #83aad4; color: #407dbf }
.button.emphasized:down { background: #b4cbe4 #b4cbe4; border-color: #83aad4; color: #407dbf }
.button:active { border: 1px solid $accent-color }
.button:disabled { background: $disabled-background-color-start $disabled-background-color-end vertical; color: $disabled-text-color; border-color: $disabled-border-color }
.button .label { pointer-events: none }
.button-bar { spacing: 0 }
.button-bar .button-bar-divider { hidden: true }
.button-bar .button { border-radius: 0; border: $normal-border-size solid $normal-border-color }
.button-bar .button:down { __background-color: $selection-background-color; __color: $selection-text-color; filter: $normal-inner-shadow }
.horizontal-button-bar .button { border-left-size: 0 }
.horizontal-button-bar .button.first { border-left-size: $normal-border-size; border-top-left-radius: $normal-border-radius; border-bottom-left-radius: $normal-border-radius }
.horizontal-button-bar .button.last { border-top-right-radius: $normal-border-radius; border-bottom-right-radius: $normal-border-radius }
.vertical-button-bar .button { border-top-size: 0 }
.vertical-button-bar .button.first { border-top-size: $normal-border-size; border-top-left-radius: $normal-border-radius; border-top-right-radius: $normal-border-radius }
.vertical-button-bar .button.last { border-bottom-left-radius: $normal-border-radius; border-bottom-right-radius: $normal-border-radius }
.button-bar.pill-buttons { padding: 5px; background-color: $solid-background-color-down; border-radius: 5px; spacing: 5px }
.button-bar.pill-buttons .button-bar-divider { hidden: false; height: 80%; width: 1px; background-color: $normal-border-color; vertical-align: center }
.button-bar.pill-buttons .button, .button-bar.pill-buttons .button.first, .button-bar.pill-buttons .button.last { border: none; background-color: none; filter: none; border-radius: 5px; border-top-left-radius: 5px; border-top-right-radius: 5px; border-bottom-left-radius: 5px; border-bottom-right-radius: 5px }
.button-bar.pill-buttons .button:down { background-color: $selection-background-color; color: $selection-text-color }
.button-bar.left-menu { background-color: $solid-background-color; border-right: $normal-border-size solid $normal-border-color }
.button-bar.left-menu .button { background-color: $solid-background-color; border-left: $normal-border-size solid $solid-background-color; width: 100px; height: 100px; icon-position: "top"; border-radius: 0px }
.button-bar.left-menu.with-bottom-button .button.last { border-top: $normal-border-size solid $normal-border-color; border-bottom: $normal-border-size solid $solid-background-color }
.button-bar.left-menu .button:hover { background-color: $solid-background-color-hover; border-left: $normal-border-size solid $solid-background-color-hover }
.button-bar.left-menu .button:down { background-color: $default-background-color; color: $normal-text-color; border-right: $normal-border-size solid $default-background-color; border-top: $normal-border-size solid $default-background-color; border-left: $normal-border-size solid $default-background-color; filter: none }
.button-bar.left-menu .button.first:down { border-top: $normal-border-size solid $normal-border-color }
.button-bar.left-menu.with-bottom-button .button.last:down { border-top: $normal-border-size solid $normal-border-color; border-bottom: $normal-border-size solid $default-background-color }
.button-bar.right-menu { background-color: $solid-background-color; border-left: $normal-border-size solid $normal-border-color }
.button-bar.right-menu .button { background-color: $solid-background-color; border-right: $normal-border-size solid $solid-background-color; width: 100px; height: 100px; icon-position: "top"; border-radius: 0px }
.button-bar.right-menu.with-bottom-button .button.last { border-top: $normal-border-size solid $normal-border-color; border-bottom: $normal-border-size solid $solid-background-color }
.button-bar.right-menu .button:hover { background-color: $solid-background-color-hover; border-right: $normal-border-size solid $solid-background-color-hover }
.button-bar.right-menu .button:down { background-color: $default-background-color; color: $normal-text-color; border-left: $normal-border-size solid $default-background-color; border-top: $normal-border-size solid $default-background-color; border-right: $normal-border-size solid $default-background-color; filter: none }
.button-bar.right-menu .button.first:down { border-top: $normal-border-size solid $normal-border-color }
.button-bar.right-menu.with-bottom-button .button.last:down { border-top: $normal-border-size solid $normal-border-color; border-bottom: $normal-border-size solid $default-background-color }
.button-bar.top-menu { background-color: $solid-background-color; border-bottom: $normal-border-size solid $normal-border-color }
.button-bar.top-menu .button { background-color: $solid-background-color; border-top: $normal-border-size solid $solid-background-color; width: 100px; height: 100px; icon-position: "top"; border-radius: 0px }
.button-bar.top-menu .button:hover { background-color: $solid-background-color-hover; border-top: $normal-border-size solid $solid-background-color-hover }
.button-bar.top-menu .button:down { background-color: $default-background-color; color: $normal-text-color; border-left: $normal-border-size solid $default-background-color; border-bottom: $normal-border-size solid $default-background-color; border-top: $normal-border-size solid $default-background-color; filter: none }
.button-bar.top-menu .button.first:down { border-left: $normal-border-size solid $normal-border-color }
.button-bar.bottom-menu { background-color: $solid-background-color; border-top: $normal-border-size solid $normal-border-color }
.button-bar.bottom-menu .button { background-color: $solid-background-color; border-bottom: $normal-border-size solid $solid-background-color; width: 100px; height: 100px; icon-position: "top"; border-radius: 0px }
.button-bar.bottom-menu .button:hover { background-color: $solid-background-color-hover; border-bottom: $normal-border-size solid $solid-background-color-hover }
.button-bar.bottom-menu .button:down { background-color: $default-background-color; color: $normal-text-color; border-left: $normal-border-size solid $default-background-color; border-bottom: $normal-border-size solid $default-background-color; border-top: $normal-border-size solid $default-background-color; filter: none }
.button-bar.bottom-menu .button.first:down { border-left: $normal-border-size solid $normal-border-color }
```

### calendars
```css
.calendar { background-color: $default-background-color; padding: 5px; border: 1px solid $normal-border-color; border-radius: 1px }
.calendar .button { padding: 8px }
.calendar .calendar-off-day { border: none; background-color: $default-background-color; cursor: default }
.calendar .calendar-day { border: none; background-color: $accent-color-lighter }
.calendar .calendar-day:hover { border: none; background-color: $selection-background-color-hover }
.calendar .calendar-day-selected { border: none; background-color: $selection-background-color; color: $selection-text-color }
.calendar-view { background-color: $default-background-color; padding: 5px; border: 1px solid $normal-border-color; border-radius: 1px }
.dropdown-popup > .calendar-view { border: none }
.calendar-view .calendar { border: none; padding: 0px }
.calendar-view .hbox { spacing: 0 }
.calendar-view #prev-month { icon: $arrow-left; vertical-align: center; border: none; background-color: $default-background-color }
.calendar-view #next-month { icon: $arrow-right; vertical-align: center; border: none; background-color: $default-background-color }
.calendar-view #current-month { vertical-align: center }
.calendar-view #current-year { text-align: right; vertical-align: center; border: none; padding-top: 1px; background-color: $default-background-color }
.calendar-view #current-year .button { background-color: $default-background-color; border: none }
```

### cards
```css
.card { background-color: $tertiary-background-color; filter: drop-shadow(0, 45, #000000, 0.1, 5, 1, 1, 3, false); border-radius: 4px; padding: 15px }
.card-title-label { font-size: 16px; color: $normal-text-color; font-bold: true }
.card-title-container { padding-bottom: 5px; width: 100% }
.card-title-line { height: 1px; width: 100%; background-color: $normal-border-color }
```

### checkboxes
```css
.checkbox { width: auto; height: auto; horizontal-spacing: 4px; cursor: pointer; color: $normal-text-color }
.checkbox:hover {  }
.checkbox:disabled { cursor: default; color: $disabled-text-color; border-color: $disabled-border-color }
.checkbox-value { border: 1px solid $normal-border-color; background-color: $tertiary-background-color; width: 18px; height: 18px; vertical-align: center; border-radius: 2px; icon: none; filter: $normal-inner-shadow; cursor: pointer }
.checkbox-value:hover { border: 1px solid $accent-color }
.checkbox-value:active { border: 1px solid $accent-color }
.checkbox-value:selected { icon: $check-selected }
.checkbox-value:disabled { background-color: $solid-background-color-disabled; border-color: $disabled-border-color; cursor: default }
.checkbox-label { vertical-align: center; cursor: pointer }
.checkbox-icon { horizontal-align: center; vertical-align: center; cursor: pointer; opacity: 1 }
.checkbox-icon:disabled { cursor: default; opacity: 0.5 }
```

### collapsible
```css
.collapsible { spacing: 0px }
.collapsible-header { padding: 5px; background-color: $solid-background-color; border-radius: 0; border: 0px solid $normal-border-color; border-color: $normal-border-color; border-bottom-width: 1px; pointer-events: all }
.collapsible-header.expanded { background-color: $solid-background-color; filter: $normal-inner-shadow }
.collapsible.last .collapsible-header.collapsed {  }
.collapsible-header:hover { background-color: $solid-background-color-hover }
.collapsible .collapsible-icon { resource: $arrow-right-square; vertical-align: center }
.collapsible .collapsible-icon.expanded { resource: $arrow-down-square }
.collapsible.expanded .collapsible-icon {  }
.collapsible .collapsible-label { width: 100%; vertical-align: center }
.collapsible-content { padding: 5px 5px; width: 100%; border-bottom: 1px solid $normal-border-color; clip: true }
.collapsible.no-padding .collapsible-content { padding: 0px }
.collapsible.last .collapsible-content { border-bottom: none }
```

### colorpickers
```css
.color-picker { padding: 0; border-radius: $normal-border-radius; initial-width: 270px; initial-height: 300px }
.color-picker .controls-container { border: $normal-border-size solid $normal-border-color; padding: 5px 2px; border-radius: $normal-border-radius; spacing: 2px }
.color-picker .controls-container #prevControls { resource: haxeui-core/styles/shared/left-square-arrow-blue.png }
.color-picker .controls-container #nextControls { resource: haxeui-core/styles/shared/right-square-arrow-blue.png }
.color-picker .controls-container .textfield, .color-picker #inputHex { width: 25px; text-align: center; border: none; filter: none; border-radius: 0px; border-bottom: $normal-border-size solid $normal-border-color; padding: 0px; padding-bottom: 1px; background-color: none; vertical-align: center }
.color-picker #inputHex { width: 100% }
.color-picker .controls-container .label { width: 55px; vertical-align: center }
.color-picker .controls-container .slider { width: 100%; vertical-align: center }
.color-picker #saturationValueContainer { border: $normal-border-size solid $normal-border-color; padding: 1px; border-radius: $normal-border-radius }
.color-picker #saturationValueIndicator { width: 10px; height: 10px; border: 2px solid white; border-opacity: .7; border-radius: 10px }
.color-picker #hueContainer { border: $normal-border-size solid $normal-border-color; padding: 1px 2px; border-radius: $normal-border-radius }
.color-picker #hueIndicator { border-radius: 2px; pointer-events: none; background-color: white; filter: drop-shadow(2, 45, #888888, 0.1, 4, 1, 30, 35, false) }
.color-picker #colorPreviewContainer { border: $normal-border-size solid $normal-border-color; padding: 2px; border-radius: $normal-border-radius; opacity: 1; filter: none }
.color-picker:disabled #colorPreviewContainer { filter: grayscale; opacity: .3 }
.color-picker #saturationValueGraph { opacity: 1; filter: none }
.color-picker:disabled #saturationValueGraph { filter: grayscale; opacity: .3 }
.color-picker #hueGraph { opacity: 1; filter: none }
.color-picker:disabled #hueGraph { filter: grayscale; opacity: .3 }
.color-picker-popup { padding-top: 4px; padding-bottom: 4px; padding-left: 4px; padding-right: 6px }
.color-picker-popup #selectedColorPreviewContainer { padding: 2px; background-color: $secondary-background-color; border: 1px solid $normal-border-color; border-radius: 2px; opacity: 1; filter: none }
.color-picker-popup:disabled #selectedColorPreviewContainer { filter: grayscale; opacity: .3 }
.dropdown-popup.no-sliders .color-picker .slider, .color-picker.no-sliders .slider { hidden: true }
.dropdown-popup.no-sliders .color-picker #controlsStack .label, .color-picker.no-sliders #controlsStack .label { width: 100% }
.dropdown-popup.no-text-inputs .color-picker .textfield, .color-picker.no-text-inputs .textfield { hidden: true }
.dropdown-popup.no-controls .color-picker .controls-preview-container, .color-picker.no-controls .controls-preview-container { hidden: true }
```

### dialogs
```css
.dialog { border: 1px solid $normal-border-color; filter: $dialog-shadow; border-radius: 4px; width: auto; height: auto; background-color: $default-background-color; padding: 2px }
.dialog-container { spacing: 0 }
.dialog-title { background-color: none; padding: 10px; background-color: $solid-background-color; border: none }
.dialog.no-title .dialog-title { hidden: true }
.dialog-title-label { width: 100%; vertical-align: center; color: $dialog-title-color; vertical-align: "center" }
.dialog-content { padding: 10px }
.dialog-content-padding { padding: 10px }
.dialog.no-padding .dialog-content { padding: 0px }
.dialog-footer-container { padding: 5px; border: none; background-color: none; background-color: $solid-background-color }
.dialog-footer { padding: 5px; horizontal-align: right }
.dialog-close-button { resource: $close; vertical-align: "center"; cursor: "pointer"; pointer-events: true; padding: 3px; border-radius: 2px }
.dialog-close-button:hover { resource: $close-hover; background-color: $selection-background-color }
.dialog-minimize-button { resource: $collapse; vertical-align: "center"; cursor: "pointer"; pointer-events: true; padding: 3px; border-radius: 2px }
.dialog-minimize-button:hover { resource: $collapse-hover; background-color: $selection-background-color }
.dialog-maximize-button { resource: $expand; vertical-align: "center"; cursor: "pointer"; pointer-events: true; padding: 3px; border-radius: 2px }
.dialog-maximize-button:hover { resource: $expand-hover; background-color: $selection-background-color }
.dialog #iconImage.info { resource: $info-large }
.dialog #iconImage.question { resource: $question-large }
.dialog #iconImage.yesno { resource: $question-large }
.dialog #iconImage.warning { resource: $warning-large }
.dialog #iconImage.error { resource: $error-large }
.messagebox { initial-width: 300px }
```

### dropdowns
```css
.dropdown { icon: $arrow-up-down; icon-position: far-right; text-align: left; padding: 6px 8px }
.dropdown .itemrenderer .label { color: $normal-text-color; cursor: pointer }
.dropdown .itemrenderer { vertical-align: center }
.dropdown.required-value { background: $warning-background-color-start $warning-background-color-end; border-color: $warning-border-color }
.dropdown.required-value:down { background-color: $warning-background-color-end }
.dropdown.invalid-value { background: $error-background-color-start $error-background-color-end; border-color: $error-border-color }
.dropdown.invalid-value:down { background-color: $error-background-color-end }
.dropdown.valid-value { background: $success-background-color-start $success-background-color-end; border-color: $success-border-color }
.dropdown.valid-value:down { background-color: $success-background-color-end }
.dropdown:down { border-color: $accent-color }
.dropdown-popup { background-color: $default-background-color; border: 1px solid $accent-color; border-top-color: $down-border-color; padding: 1px }
.dropdown-popup.popup-from-bottom { border: 1px solid $accent-color; border-bottom-color: $down-border-color }
.dropdown-popup .listview .itemrenderer { padding: 6px 8px }
.dropdown-popup > .scrollview, .dropdown-popup > .scrollview:active, .dropdown-popup > .dropdown-search-container > .scrollview, .dropdown-popup > .dropdown-search-container > .scrollview:active { border: none; border-radius: 0px }
.dropdown-filler { background-color: $accent-color; height: 1px }
.dropdown-search-container { spacing: 0 }
.dropdown-search-field-container { width: 100%; padding: 0px }
.dropdown-search-field { width: 100%; border: none; border-radius: 0px; icon: $search }
.dropdown-search-field-separator { height: 1px; width: 100%; background-color: $down-border-color }
.dropdown:mobile { mode: mobile }
.dropdown-popup:mobile { width: 75% }
```

### frames
```css
.frame { width: auto; height: auto; padding: 0px; horizontal-spacing: 3px }
.frame-border { border-right: 1px solid $normal-border-color; border-left: 1px solid $normal-border-color; border-bottom: 1px solid $normal-border-color }
.frame-border:disabled { border-right: 1px solid $disabled-border-color; border-left: 1px solid $disabled-border-color; border-bottom: 1px solid $disabled-border-color }
.frame-contents { padding: 10px; padding-top: 5px }
.frame.no-padding .frame-contents { padding: 1px; padding-top: 1px }
.frame-title { color: $normal-text-color; font-weight: bold }
.frame-title:disabled { color: $disabled-text-color }
.frame-left-line { width: 10px }
.frame-left-line, .frame-right-line { background-color: $normal-border-color; height: 1px }
.frame-left-line:disabled, .frame-right-line:disabled { background-color: $disabled-border-color; height: 1px }
.frame .frame-header { horizontal-align: right; vertical-align: center; margin-right: 10px; margin-left: 0px; spacing: 5px }
.frame.collapsible-frame .frame-title, .frame.collapsible-frame .frame-icon { pointer-events: true }
.frame.collapsible-frame .frame-contents.expanded, .frame.collapsible-frame .frame-border.expanded { hidden: false }
.frame.collapsible-frame .frame-contents.collapsed, .frame.collapsible-frame .frame-border.collapsed { hidden: true }
.frame-collapse-expand-icon.expanded { resource: "haxeui-core/styles/shared/expanded-blue.png"; pointer-events: true }
.frame-collapse-expand-icon.collapsed { resource: "haxeui-core/styles/shared/collapsed-blue.png"; pointer-events: true }
```

### last
```css
.component:active { __border: 1px solid $accent-color }
.component:activatable { border: 1px solid $accent-color }
```

### listview
```css
.listview .listview-contents { spacing: 0; width: 100%; padding: 0px }
.listview .listview-contents > .itemrenderer { cursor: pointer }
.listview .listview-contents > .itemrenderer .label { color: $normal-text-color; cursor: pointer }
.listview .even { background-color: $tertiary-background-color }
.listview .even:hover { background-color: $selection-background-color-hover }
.listview .odd { background-color: $solid-background-color-alt }
.listview .odd:hover { background-color: $selection-background-color-hover }
.listview .listview-contents > .itemrenderer { height: auto; padding: 6px }
.listview .listview-contents > .itemrenderer:selected { background-color: $selection-background-color; color: $selection-text-color }
.listview .listview-contents > .itemrenderer:selected .label { color: $selection-text-color }
.listview:disabled .label { color: $disabled-text-color }
.listview.left-menu { border: none; padding: 0px; border-radius: 0; background-color: $solid-background-color; mode: mobile; border-right: 1px solid $normal-border-color }
.listview.left-menu .vertical-scroll .deinc, .listview.left-menu .vertical-scroll .inc { hidden: true }
.listview.left-menu .vertical-scroll { background-color: none; width: 9px; padding: 2px }
.listview.left-menu .vertical-scroll .thumb { background-opacity: .3; width: 5px; border-radius: 4px }
.listview.left-menu .listview-contents {  }
.listview.left-menu .even { background-color: $solid-background-color; border-right: 1px solid $normal-border-color; border-bottom: 1px solid $normal-border-color; padding-top: 8px; padding-bottom: 8px }
.listview.left-menu .even:hover { background-color: $solid-background-color-hover; border-right: 1px solid $normal-border-color; padding-top: 8px; padding-bottom: 8px }
.listview.left-menu .odd { background-color: $solid-background-color; border-right: 1px solid $normal-border-color; border-bottom: 1px solid $normal-border-color; padding-top: 8px; padding-bottom: 8px }
.listview.left-menu .odd:hover { background-color: $solid-background-color-hover; border-right: 1px solid $normal-border-color; padding-top: 8px; padding-bottom: 8px }
.listview.left-menu .listview-contents > .itemrenderer:selected { background-color: $default-background-color; color: $normal-text-color; border-right: 1px solid $default-background-color }
.listview.left-menu .listview-contents > .itemrenderer:selected .label { color: $normal-text-color }
.listview.left-menu .vertical-scroll { opacity: .5; width: 8px; padding: 2px; background-color: none; border: none }
```

### main
```css
.component {  }
.absolute { clip: true }
.custom-component, .animation { width: auto; height: auto }
.modal-background { background-color: $modal-background-color; opacity: 0.75 }
.modal-component { filter: blur(1) }
.popup { filter: drop-shadow(2, 45, #000000, 0.15, 6, 1, 30, 35, false) }
0% { opacity: 0 }
100% { opacity: 1 }
.fade-in { animation: animationFadeIn 0.1s linear 0s 1 }
.fade-out { animation: animationFadeIn 0.1s linear 0s 1 reverse }
.default-background { background-color: $default-background-color }
.default-background-solid { background-color: $solid-background-color }
.text-tiny { font-size: 10px }
.text-small { font-size: 11px }
.text-normal { font-size: 13px }
.box, .vbox, .hbox, .continuoushbox, .hgrid, .vgrid, .grid { spacing: 5px 5px; width: auto; height: auto }
.label { width: auto; height: auto; content-type: auto; color: $normal-text-color }
.label:disabled { color: $disabled-text-color }
.link { color: $accent-color-darker; font-underline: true; cursor: pointer; pointer-events: true }
.link:hover { color: $accent-color }
.link:down { color: $accent-color-darker }
.link:disabled { color: $disabled-text-color }
.image { width: auto; height: auto; opacity: 1 }
.image:disabled { filter: grayscale; opacity: .3 }
.draggable { cursor: move }
.dragging {  }
.basicitemrenderer { width: 100% }
.basic-renderer-container { width: 100% }
.basic-renderer-label { width: 100% }
.basicitemrenderer.auto-size { width: auto }
.basicitemrenderer.auto-size .basic-renderer-container { width: auto }
.basicitemrenderer.auto-size .basic-renderer-label { width: auto }
.section-header { width: 100%; padding-bottom: 5px; padding-top: 15px }
.section-header .label { font-weight: bold; color: $normal-text-color }
.section-header .line { height: 1px; width: 100%; background-color: $normal-border-color }
.section-header.first { padding-top: 0px }
```

### menus
```css
.menubar { background-color: $solid-background-color; padding: 6px; border-bottom-width: 1px; border-bottom-color: $normal-border-color; filter: $menu-shadow }
.menubar-button { background-color: $solid-background-color; border: none; color: $normal-text-color; vertical-align: center }
.menubar.rounded .menubar-button { border-radius: 3px }
.menubar-button:hover { background-color: $selection-background-color; color: $selection-text-color }
.menubar-button:down { background-color: $secondary-background-color; color: $down-text-color; border: 1px solid $normal-border-color; border-bottom-width: 0px; border-bottom-size: 0px }
.menubar-button-no-children { background-color: $solid-background-color; border: none; color: $normal-text-color; vertical-align: center }
.menubar-button-no-children:hover { background-color: $selection-background-color; color: $selection-text-color }
.menubar-button-no-children:down { background-color: $secondary-background-color; color: $down-text-color; border: 1px solid $normal-border-color }
.menubar-button:disabled { color: $disabled-text-color }
.menu { background-color: $secondary-background-color; padding: 1px; border: 1px solid $normal-border-color; filter: $menu-shadow; spacing: 0; initial-width: 200px }
.menu.rounded { border-bottom-left-radius: 4px; border-bottom-right-radius: 4px; border-top-right-radius: 4px; border-top-left-radius: 4px; padding: 4px }
.menu.primary-menu.rounded { border-bottom-left-radius: 4px; border-bottom-right-radius: 4px; border-top-right-radius: 4px; border-top-left-radius: 0px; padding: 4px }
.menu.auto-width { width: auto; initial-width: none }
.menu.expanded { border-top-width: 0px; border-top-size: 0px }
.menu-filler { background-color: $normal-border-color; height: 1px }
.menuitem { background-color: $secondary-background-color; padding: 6px; padding-left: 12px; cursor: pointer }
.menuitem-label, .menuitem-checkbox, .menuitem-optionbox, .menuitem-shortcut-label { vertical-align: center }
.menuitem-label:disabled, .menuitem-shortcut-label:disabled { color: $disabled-text-color }
.menuitem-shortcut-label { text-align: right; vertical-align: center; horizontal-align: right }
.menuitem-icon { vertical-align: center }
.menuitem:hover, .menuitem:selected { background-color: $selection-background-color }
.menuitem .label:hover, .menuitem .label:selected, .menuitem-checkbox:hover, .menuitem-checkbox:selected, .menuitem-optionbox:hover, .menuitem-optionbox:selected { color: $selection-text-color }
.menuitem-expandable { resource: $arrow-right; vertical-align: "center" }
.menuseparator { width: 100%; height: auto }
.menuseparator-line { height: 1px; width: 100%; background-color: $normal-border-color; horizontal-align: "center" }
.menu.rounded .menuitem { border-radius: 3px }
.menu.rounded .menuseparator { padding-top: 3px; padding-bottom: 3px }
```

### notifications
```css
.notification { width: 300px; height: auto; background-color: $secondary-background-color; border-radius: 4px; border: 1px solid $normal-border-color; padding: 10px; filter: $dialog-shadow }
.notification.blue-notification { background-color: $accent-color-lighter; border-color: $selection-background-color }
.notification.yellow-notification { background-color: $warning-background-color-start; border-color: $warning-border-color }
.notification.red-notification { background-color: $error-background-color-start; border-color: $error-border-color }
.notification.green-notification { background-color: $success-background-color-start; border-color: $success-border-color }
.notification #title { font-weight: bold }
.notification-close-button { resource: $close; vertical-align: "center"; cursor: "pointer"; pointer-events: true; padding: 3px; border-radius: 2px }
.notification-close-button:hover { resource: $close-hover; background-color: $selection-background-color }
.notification .scrollview { border: none; background-color: none }
.notification .scrollview-contents { padding-top: 0; padding-bottom: 0; padding-left: 0 }
.notification .vertical-scroll { border: none }
.notification.info #notificationIcon { resource: haxeui-core/styles/shared/info-large.png }
.notification.error #notificationIcon { resource: haxeui-core/styles/shared/error-large.png }
.notification.warning #notificationIcon { resource: haxeui-core/styles/shared/warning-large.png }
.notification.success #notificationIcon { resource: haxeui-core/styles/shared/tick-large.png }
```

### optionboxes
```css
.optionbox { width: auto; height: auto; horizontal-spacing: 4px; cursor: pointer; color: $normal-text-color }
.optionbox:hover {  }
.optionbox:disabled { cursor: default; color: $disabled-text-color; border-color: $disabled-border-color }
.optionbox-value { border: 1px solid $normal-border-color; background-color: $tertiary-background-color; width: 18px; height: 18px; vertical-align: top; border-radius: 9px; icon: none; filter: $normal-inner-shadow; cursor: pointer }
.optionbox-value:hover { border: 1px solid $accent-color }
.optionbox-value:active { border: 1px solid $accent-color }
.optionbox-value:selected { icon: $option-selected }
.optionbox-value:disabled { background-color: $solid-background-color-disabled; border-color: $disabled-border-color; cursor: default }
.optionbox-label { vertical-align: center; cursor: pointer }
.optionbox-icon { horizontal-align: center; vertical-align: center; cursor: pointer; opacity: 1 }
.optionbox-icon:disabled { cursor: default; opacity: 0.5 }
```

### panels
```css
.panel { border: 1px solid $normal-border-color; border-radius: 4px; padding: 1px; spacing: 0px; filter: drop-shadow(1, 45, #888888, 0.2, 15, 2, 1, 3, false); background-color: $default-background-color }
.panel.no-shadow { filter: none }
.panel-content { padding: 5px; height: auto }
.panel.no-padding .panel-content { padding: 0px }
.panel-header { background-color: $solid-background-color; border-top-left-radius: 4px; border-top-right-radius: 4px; padding: 5px; border-bottom: 1px solid $normal-border-color; width: 100% }
.panel-footer { background-color: $solid-background-color; border-bottom-left-radius: 4px; border-bottom-right-radius: 4px; padding: 5px; border-top: 1px solid $normal-border-color; width: 100% }
```

### pickers
```css
.item-picker { padding: 6px 5px; height: auto; width: auto; border: 1px solid $normal-border-color; border-radius: 2px; background: $normal-background-color-start $normal-background-color-end vertical }
.item-picker:hover { background: $hover-background-color-start $hover-background-color-end vertical; color: $hover-text-color; border: $normal-border-size solid $hover-border-color }
.item-picker.selected { background-color: $down-background-color-start; color: $hover-text-color; border-color: $hover-border-color; filter: drop-shadow(1, 45, #888888, 0.1, 1, 1, 1, 3, true); border-color: $accent-color }
.item-picker:active { border: 1px solid $accent-color }
.item-picker-panel-filler { background-color: $accent-color }
.item-picker-trigger { pointer-events: true }
.item-picker-trigger-icon { resource: $arrow-up-down; vertical-align: center }
.item-picker.no-icon .image { hidden: true }
.item-picker.no-text .label { hidden: true }
.item-picker.no-trigger-icon .item-picker-trigger-icon, .item-picker.no-trigger-icon .item-picker-trigger-icon-container { hidden: true }
.item-picker-container.position-down { padding: 1px; border: 1px solid $accent-color; border-top-color: $down-border-color; margin-top: -1px; filter: box-shadow(2, 2, #000000, 0.15, 6) }
.item-picker-container.rounded.position-down { border-top-right-radius: 0px; border-bottom-left-radius: 4px; border-bottom-right-radius: 4px; padding: 4px; background-color: $secondary-background-color }
.item-picker-container.rounded.position-down.extended-right { border-top-right-radius: 4px }
.item-picker-container.rounded.position-down.extended-left { border-top-left-radius: 4px }
.item-picker-container.position-up { padding: 1px; border: 1px solid $accent-color; border-bottom-color: $down-border-color; margin-top: -1px; filter: box-shadow(2, -2, #000000, 0.15, 6) }
.item-picker-container.rounded.position-up { border-bottom-right-radius: 0px; border-top-left-radius: 4px; border-top-right-radius: 4px; padding: 4px; background-color: $secondary-background-color }
.month-picker { padding: 1px; border: 1px solid $normal-border-color; border-radius: 2px; background: $normal-background-color-start $normal-background-color-end vertical; filter: $normal-inner-shadow }
.month-picker .option-stepper { border: none; filter: none; background: none }
.month-picker .option-stepper .label { background: none; padding: 5px 8px }
.month-picker .option-stepper .button { background: none; padding: 0px 6px }
.month-picker .option-stepper .button:hover { background: $hover-background-color-start $hover-background-color-end vertical }
.month-picker .option-stepper .stepper-deinc:hover { border-right: 1px solid $normal-border-color }
.month-picker .option-stepper .stepper-inc:hover { border-left: 1px solid $normal-border-color }
.month-picker .option-stepper .button:down { background-color: $down-background-color-start; filter: $normal-inner-shadow }
.month-picker #itemPickerTrigger { padding: 5px 5px; background: $normal-background-color-start $normal-background-color-end vertical; border-left: 1px solid $normal-border-color }
.month-picker #itemPickerTrigger:hover { background: $hover-background-color-start $hover-background-color-end vertical }
.month-picker #itemPickerTrigger.selected { background-color: $down-background-color-start; filter: $normal-inner-shadow; border-left: 1px solid $down-border-color }
.month-picker:active { border: 1px solid $accent-color }
.month-picker.selected { border: 1px solid $accent-color }
.month-picker-panel { background-color: $default-background-color }
.month-deinc { resource: $arrow-left }
.month-inc { resource: $arrow-right }
.month-button { height: 48px; border: none; background-color: $normal-background-color-end }
.month-button:hover { border: 1px solid $normal-border-color }
.month-button.selected { border: 1px solid $accent-color }
.month-button:disabled { background-color: $default-background-color }
.month-picker-panel #yearLabel { background-color: $normal-background-color-start; border-top: 1px solid $normal-border-color }
.menuitempicker-panel #primaryPickerMenu { border: none; padding: none; border-radius: none; filter: none }
.menu.menuitempicker.secondary-menu { border-color: $accent-color }
.menuitempicker-panel #primaryPickerMenu .menuitem { __border-top-left-radius: 0px; __border-top-right-radius: 0px; __border-bottom-left-radius: 0px; __border-bottom-right-radius: 0px }
```

### progressbars
```css
0% { start: 0; end: 25 }
50% { start: 75; end: 100 }
100% { start: 0; end: 25 }
.progress:indeterminate { animation: indeterminate 1s ease 0s infinite }
.progress-value { border: none; border-radius: 1px }
.horizontal-progress { background: $normal-background-color-end $normal-background-color-start vertical; initial-width: 150px; initial-height: 8px }
.horizontal-progress .progress-value { background: $accent-gradient-start $accent-gradient-end vertical; height: 100% }
.horizontal-progress:disabled { border-color: $disabled-border-color }
.horizontal-progress:disabled .progress-value { background: $disabled-background-color-start $disabled-background-color-end vertical }
.vertical-progress { background: $normal-background-color-end $normal-background-color-start horizontal; initial-width: 8px; initial-height: 150px }
.vertical-progress .progress-value { background: $accent-gradient-start $accent-gradient-end horizontal; width: 100% }
.vertical-progress:disabled .progress-value { background: $disabled-background-color-start $disabled-background-color-end horizontal }
.vertical-progress:disabled { border-color: $disabled-border-color }
```

### propertygrids
```css
.property-grid .scrollview-contents { width: 100%; padding: 0px; spacing: 0px }
.property-grid .property-group { width: 100% }
.property-grid .property-group .collapsible-content { padding: 0; spacing: 0; width: 100% }
.property { width: 100%; border-bottom: 1px solid $normal-border-color; spacing: 0 }
.property.scrolling.last { border-bottom: none }
.property-label-container { width: 50%; height: 100%; vertical-align: center; padding-left: 5px; border-right: 1px solid $normal-border-color }
.property-label { width: 100%; vertical-align: center }
.property-editor { width: 50%; padding-bottom: 1px }
.property-editor-text {  }
.property-editor-text .textfield { border: none; border-radius: none; filter: none }
.property-editor-options .horizontal-button-bar { border: none; padding: none; background-color: blue }
.property-editor-options .horizontal-button-bar .button { padding-left: 0; padding-right: 0 }
.property-editor-options .horizontal-button-bar .button { border: none; border-right: 1px solid $normal-border-color; border-top-left-radius: 0px; border-top-right-radius: 0px; border-bottom-left-radius: 0px; border-bottom-right-radius: 0px }
.property-editor-options .horizontal-button-bar .button.last { border-right: none }
.property-editor-list .dropdown { border: none; border-radius: 0 }
.property-editor-color .dropdown { border: none; border-radius: 0 }
.property-editor-date .dropdown { border: none; border-radius: 0 }
.property-editor-number .number-stepper { border: none }
.property-editor-boolean { padding: 5px }
.property-editor-boolean .checkbox { horizontal-align: center }
.property-editor-file { padding-left: 5px }
.property-editor-file .label { vertical-align: center }
.property-editor-file .button { border: none; padding: 5px 8px; border-radius: none; border-left: 1px solid $normal-border-color }
.property-editor-dropdown-popup { margin-top: 1px; margin-left: -1px; margin-right: -1px }
.property-editor-dropdown-popup .dropdown-filler {  }
```

### propertygrids_old
```css
.property-grid_o-l-d {  }
.property-grid_o-l-d .scrollview-contents { padding: 0; width: 100%; spacing: 0 }
.property-group_o-l-d { width: 100%; spacing: 0 }
.property-group-header_o-l-d { background-color: $solid-background-color; pointer-events: true; width: 100%; padding: 5px; border-color: $normal-border-color; border-bottom-width: 1px; border-bottom-size: 1px; cursor: pointer }
.property-group-header_o-l-d.scrolling { border-right-width: 0px; border-right-size: 0px }
.property-group-header_o-l-d:hover { background-color: $solid-background-color-hover }
.property-group-header-icon_o-l-d { vertical-align: center }
.property-group-header_o-l-d:expanded .property-group-header-icon_o-l-d { resource: $arrow-down-square }
.property-group-header_o-l-d:collapsed .property-group-header-icon_o-l-d { resource: $arrow-right-square }
.property-group-header-label_o-l-d { vertical-align: center; width: 100% }
.property-group-contents_o-l-d { width: 100%; spacing: 1; background-color: $normal-border-color; padding-bottom: 1px }
.property-group_o-l-d.last .property-group-contents_o-l-d.scrolling { padding-bottom: 0px }
.property-group-contents_o-l-d.scrolling { padding-right: 0px }
.property-group-item-label-container_o-l-d { width: 50%; background-color: $secondary-background-color; height: 100%; padding-left: 5px }
.property-group-item-editor-container_o-l-d { width: 50%; background-color: $secondary-background-color }
.property-group-item-label_o-l-d { vertical-align: center }
.property-group-item-editor_o-l-d { width: 100% }
.property-group_o-l-d .textfield { border: none; filter: none; border-radius: 0 }
.property-group_o-l-d .checkbox { padding: 5px; padding-left: 4px; width: auto; horizontal-align: center }
.property-group_o-l-d .checkbox .checkbox-value {  }
.property-group_o-l-d .number-stepper { padding: 0; border: none }
.property-group_o-l-d .number-stepper .stepper-value { filter: none }
.property-group_o-l-d .number-stepper .stepper-deinc { border-right: 1px solid $normal-border-color }
.property-group_o-l-d .number-stepper .stepper-inc { border-left: 1px solid $normal-border-color }
.property-group_o-l-d .dropdown { border: none; border-radius: none }
.property-group_o-l-d .button { border: none; border-radius: none }
```

### ranges
```css
.range { border: 1px solid $normal-border-color; padding: 1px; border-radius: 2px; filter: $normal-inner-shadow }
.range-value { border: none; border-radius: 1px }
.horizontal-range { background: $normal-background-color-end $normal-background-color-start vertical; initial-width: 150px; initial-height: 8px }
.horizontal-range .range-value { background: $accent-gradient-start $accent-gradient-end vertical; height: 100% }
.horizontal-range:disabled { border-color: $disabled-border-color }
.horizontal-range:disabled .range-value { background: $disabled-background-color-start $disabled-background-color-end vertical }
.vertical-range { background: $normal-background-color-end $normal-background-color-start horizontal; initial-width: 8px; initial-height: 150px }
.vertical-range .range-value { background: $accent-gradient-start $accent-gradient-end horizontal; width: 100% }
.vertical-range:disabled .range-value { background: $disabled-background-color-start $disabled-background-color-end horizontal }
.vertical-range:disabled { border-color: $disabled-border-color }
```

### rules
```css
.rule { background-color: $normal-border-color }
.horizontal-rule { height: 1px; width: 100%; horizontal-align: "center" }
.vertical-rule { width: 1px; vertical-align: "center" }
```

### scrollbars
```css
.scroll { background-color: none; padding: 0px; background-color: $scrollbar-background-color }
.scroll .button { width: 7px; height: 7px; background-color: $scrollbar-button-color; border-radius: 0; border: none; filter: none; opacity: 0.6 }
.scroll .button:hover { opacity: 1 }
.scroll:disabled .button { opacity: .3 }
.vertical-scroll { width: 8px; padding-left: 1px; border-left: 1px solid $normal-border-color }
.horizontal-scroll { height: 8px; padding-top: 1px; border-top: 1px solid $normal-border-color }
.scrollview.borderless > .scroll .button, .textarea.borderless > .scroll .button { width: 8px; height: 8px }
.scrollview.borderless > .vertical-scroll, .textarea.borderless > .vertical-scroll { padding-left: 0px; border-left: none }
.scrollview.borderless > .horizontal-scroll, .textarea.borderless > .horizontal-scroll { padding-top: 0px; border-top: none }
.classic-scrolls .scroll, .scroll.classic-scrolls { background-color: #E9E9E9; border: none; padding: 0 }
.classic-scrolls .scroll .button, .scroll.classic-scrolls .button { border-radius: 0; border: none; background-color: #E9E9E9; padding: 0; filter: none; hidden: false; width: 17px; height: 17px; opacity: 1 }
.classic-scrolls .scroll .button:hover, .scroll.classic-scrolls .button:hover { background-color: #D7D7D7 }
.classic-scrolls .scroll .button:down, .scroll.classic-scrolls .button:down { background-color: #525252; filter: none }
.classic-scrolls .scroll .thumb, .scroll.classic-scrolls .thumb { background-color: #C6C6C6 }
.classic-scrolls .scroll .thumb:hover, .scroll.classic-scrolls .thumb:hover { background-color: #AAAAAA }
.classic-scrolls .scroll .thumb:down, .scroll.classic-scrolls .thumb:down { background-color: #525252 }
.classic-scrolls .scroll .thumb:disabled, .scroll.classic-scrolls .thumb:disabled { background-color: #DDDDDD }
.classic-scrolls .vertical-scroll, .vertical-scroll.classic-scrolls { width: 17px }
.classic-scrolls .vertical-scroll .deinc, .vertical-scroll.classic-scrolls .deinc { icon: "haxeui-core/styles/shared/up-arrow-dark.png" }
.classic-scrolls .vertical-scroll .deinc:down, .vertical-scroll.classic-scrolls .deinc:down { icon: "haxeui-core/styles/shared/up-arrow-bright.png" }
.classic-scrolls .vertical-scroll .inc, .vertical-scroll.classic-scrolls .inc { icon: "haxeui-core/styles/shared/down-arrow-dark.png" }
.classic-scrolls .vertical-scroll .inc:down, .vertical-scroll.classic-scrolls .inc:down { icon: "haxeui-core/styles/shared/down-arrow-bright.png" }
.classic-scrolls .horizontal-scroll, .horizontal-scroll.classic-scrolls { height: 17px }
.classic-scrolls .horizontal-scroll .deinc, .horizontal-scroll.classic-scrolls .deinc { icon: "haxeui-core/styles/shared/left-arrow-dark.png" }
.classic-scrolls .horizontal-scroll .deinc:down, .horizontal-scroll.classic-scrolls .deinc:down { icon: "haxeui-core/styles/shared/left-arrow-bright.png" }
.classic-scrolls .horizontal-scroll .inc, .horizontal-scroll.classic-scrolls .inc { icon: "haxeui-core/styles/shared/right-arrow-dark.png" }
.classic-scrolls .horizontal-scroll .inc:down, .horizontal-scroll.classic-scrolls .inc:down { icon: "haxeui-core/styles/shared/right-arrow-bright.png" }
.scroll:mobile .inc, .scroll:mobile .deinc { hidden: true }
.horizontal-scroll:mobile { opacity: .5; height: 8px; padding: 2px; background-color: none; border: none }
.horizontal-scroll:mobile .thumb { height: 4px; border-radius: 4px }
.vertical-scroll:mobile { opacity: .5; width: 8px; padding: 2px; background-color: none; border: none }
.vertical-scroll:mobile .thumb { width: 4px; border-radius: 4px }
```

### scrollview
```css
.scrollview { border: 1px solid $normal-border-color; border-radius: 2px; padding: 0px; width: auto; height: auto; background-color: $tertiary-background-color }
.scrollview .scrollview-contents { height: auto; spacing: 5px; padding: 5px; border: none }
.scrollview.no-padding .scrollview-contents { padding: 0px }
.scrollview.no-border { border: none }
.scrollview.no-background { background-color: none }
.scrollview.no-border .scroll { border: none }
.scrollview.no-border .vertical-scroll { border: none }
.scrollview.no-border .horizontal-scroll { border: none }
.scrollview:active { border: 1px solid $accent-color }
.scrollview .empty-contents-component { horizontal-align: center; vertical-align: center }
.scrollview:mobile { mode: mobile }
```

### sidebars
```css
.sidebar-modal-background { background-color: $modal-background-color; opacity: 0.60 }
.sidebar { margin: 50px; background-color: $solid-background-color; padding: 5px; filter: drop-shadow(1, 45, #000000, 0.1, 30, 2, 1, 3, false) }
.sidebar.no-filter { filter: none }
.sidebar.no-background { background-color: none }
.sidebar.no-padding { padding: 0 }
.sidebar:left { border-right: 1px solid $normal-border-color }
.sidebar:right { border-left: 1px solid $normal-border-color }
.sidebar:top { border-bottom: 1px solid $normal-border-color }
.sidebar:bottom { border-top: 1px solid $normal-border-color }
.sideBarModifyContent { animation: sideBarModifyContent 0.3s ease 0s 1 }
.sideBarRestoreContent { animation: sideBarRestoreContent 0.3s ease 0s 1 }
0% {  }
100% {  }
0% {  }
100% {  }
.showSideBarLeft { animation: showSideBarLeft 0.3s ease 0s 1 }
.hideSideBarLeft { animation: showSideBarLeft 0.3s ease 0s 1 reverse backwards }
0% {  }
100% {  }
.showSideBarRight { animation: showSideBarRight 0.3s ease 0s 1 }
.hideSideBarRight { animation: showSideBarRight 0.3s ease 0s 1 reverse backwards }
0% {  }
100% {  }
.showSideBarTop { animation: showSideBarTop 0.3s ease 0s 1 }
.hideSideBarTop { animation: showSideBarTop 0.3s ease 0s 1 reverse backwards }
0% {  }
100% {  }
.showSideBarBottom { animation: showSideBarBottom 0.3s ease 0s 1 }
.hideSideBarBottom { animation: showSideBarBottom 0.3s ease 0s 1 reverse backwards }
0% {  }
100% {  }
```

### sliders
```css
.horizontal-slider { padding-left: 5px; padding-right: 5px; padding-top: 3px; padding-bottom: 3px; height: auto; initial-width: 150px; border-radius: $normal-border-radius }
.horizontal-slider.major-ticks, .horizontal-slider.minor-ticks { padding-top: 6px; padding-bottom: 6px }
.horizontal-slider:active .button { border: 1px solid $accent-color }
.horizontal-slider:active .range { border: 1px solid $accent-color }
.horizontal-slider .slider-value { width: 100%; height: 8px; border-radius: 1px; vertical-align: center; cursor: pointer }
.horizontal-slider.with-center .range-value { border-radius: 0px }
.horizontal-slider .minor-tick { margin-top: 10px; background-color: $normal-border-color; width: 1px; height: 4px; vertical-align: center }
.horizontal-slider .major-tick { margin-top: 12px; background-color: $normal-border-color; width: 1px; height: 8px; vertical-align: center }
.horizontal-slider .button { width: 11px; height: 20px; border-radius: 2px; vertical-align: center; filter: none }
.vertical-slider { padding-top: 5px; padding-bottom: 5px; padding-left: 3px; padding-right: 3px; width: auto; initial-height: 150px }
.vertical-slider.major-ticks, .vertical-slider.minor-ticks { padding-left: 6px; padding-right: 6px }
.vertical-slider:active .button { border: 1px solid $accent-color }
.vertical-slider:active .range { border: 1px solid $accent-color }
.vertical-slider .slider-value { height: 100%; width: 8px; border-radius: 2px; horizontal-align: center; cursor: pointer }
.vertical-slider.with-center .range-value { border-radius: 0px }
.vertical-slider .minor-tick { margin-left: 10px; background-color: $normal-border-color; width: 4px; height: 1px; horizontal-align: center }
.vertical-slider .major-tick { margin-left: 12px; background-color: $normal-border-color; width: 8px; height: 1px; horizontal-align: center }
.vertical-slider .button { width: 20px; height: 11px; border-radius: 2px; horizontal-align: center; filter: none }
.slider.simple-slider .button { height: 12px; width: 12px }
.slider.simple-slider .range-value { background-color: none }
```

### splitters
```css
.splitter { spacing: 0 }
.vertical-splitter-gripper { width: 100%; height: 6px; cursor: row-resize; pointer-events: true }
.vertical-splitter-gripper:hover { background-color: $solid-background-color }
.vertical-splitter-gripper:down { background-color: $solid-background-color-down }
.vertical-splitter-gripper .image { resource: $gripper-horizontal; horizontal-align: center; vertical-align: center }
.horizontal-splitter-gripper { width: 6px; height: 100%; cursor: col-resize; pointer-events: true }
.horizontal-splitter-gripper:hover { background-color: $solid-background-color }
.horizontal-splitter-gripper:down { background-color: $solid-background-color-down }
.horizontal-splitter-gripper .image { resource: $gripper-vertical; horizontal-align: center; vertical-align: center }
```

### steppers
```css
.stepper { spacing: 0 }
.stepper-button { padding: 3px; padding-top: 4px; padding-bottom: 4px; border-radius: 0; border: none; background-color: $solid-background-color; opacity: 1 }
.stepper-button:hover { background-color: $solid-background-color-hover }
.stepper-button:down { background-color: $solid-background-color-down }
.stepper-button:disabled { background-color: $solid-background-color-disabled }
.stepper-inc { icon: $arrow-up }
.stepper-deinc { icon: $arrow-down }
.stepper-inc:down { icon: $arrow-up }
.stepper-deinc:down { icon: $arrow-down }
.stepper-step .stepper-inc, .stepper-step .stepper-deinc { height: 50% }
.number-stepper { padding: 0px; height: auto; initial-width: 80px; border: $normal-border-size solid $normal-border-color; border-radius: $normal-border-radius; filter: $normal-inner-shadow; background-color: $tertiary-background-color }
.number-stepper .stepper-value { text-align: center; border: none; background-color: none; filter: none; margin-top: 0px }
.number-stepper .stepper-deinc { icon: $arrow-left; padding-left: 4px; padding-right: 4px; border: none; background-color: $scrollbar-background-color; border-radius: 0; opacity: 1 }
.number-stepper .stepper-deinc:hover { background-color: $scrollbar-background-color }
.number-stepper .stepper-deinc:down { background-color: $scrollbar-button-color; icon: $arrow-left }
.number-stepper .stepper-deinc:disabled { opacity: 0.5; background-color: $scrollbar-background-color }
.number-stepper .stepper-inc { icon: $arrow-right; padding-left: 4px; padding-right: 4px; border: none; background-color: $scrollbar-background-color; border-radius: 0; opacity: 1 }
.number-stepper .stepper-inc:hover { background-color: $scrollbar-background-color }
.number-stepper .stepper-inc:down { background-color: $scrollbar-button-color; icon: $arrow-right }
.number-stepper .stepper-inc:disabled { opacity: 0.5; background-color: $scrollbar-background-color }
.number-stepper.required-value { background-color: $warning-background-color-start; border-color: $warning-border-color }
.number-stepper.invalid-value { background-color: $error-background-color-start; border-color: $error-border-color }
.number-stepper.valid-value { background-color: $success-background-color-start; border-color: $success-border-color }
.number-stepper:active { border: 1px solid $accent-color }
.number-stepper.classic-stepper { layout: classic }
.number-stepper.classic-stepper .stepper-deinc { icon: $arrow-down }
.number-stepper.classic-stepper .stepper-inc { icon: $arrow-up }
.number-stepper.classic-stepper .stepper-deinc:down { icon: $arrow-down }
.number-stepper.classic-stepper .stepper-inc:down { icon: $arrow-up }
.number-stepper.classic-stepper .stepper-value { text-align: left; margin-top: 0px }
.option-stepper { padding: 0px; height: auto; initial-width: 100px; border: $normal-border-size solid $normal-border-color; border-radius: $normal-border-radius; filter: $normal-inner-shadow; background-color: $tertiary-background-color }
.option-stepper .stepper-value { text-align: center; border: none; background-color: none; filter: none; margin-top: 0px; padding: 6px }
.option-stepper .stepper-deinc { icon: $arrow-left; padding-left: 4px; padding-right: 4px; border: none; background-color: $scrollbar-background-color; border-radius: 0; opacity: 1 }
.option-stepper .stepper-deinc:hover { background-color: $scrollbar-background-color }
.option-stepper .stepper-deinc:down { background-color: $scrollbar-button-color; icon: $arrow-left }
.option-stepper .stepper-deinc:disabled { opacity: 0.5; background-color: $scrollbar-background-color }
.option-stepper .stepper-inc { icon: $arrow-right; padding-left: 4px; padding-right: 4px; border: none; background-color: $scrollbar-background-color; border-radius: 0; opacity: 1 }
.option-stepper .stepper-inc:hover { background-color: $scrollbar-background-color }
.option-stepper .stepper-inc:down { background-color: $scrollbar-button-color; icon: $arrow-right }
.option-stepper .stepper-inc:disabled { opacity: 0.5; background-color: $scrollbar-background-color }
.option-stepper.required-value { background-color: $warning-background-color-start; border-color: $warning-border-color }
.option-stepper.invalid-value { background-color: $error-background-color-start; border-color: $error-border-color }
.option-stepper.valid-value { background-color: $success-background-color-start; border-color: $success-border-color }
.option-stepper:active { border: 1px solid $accent-color }
```

### switches
```css
.switch { width: auto; height: auto; horizontal-spacing: 5px }
.switch-label { vertical-align: center }
.switch-button-sub { background-color: $default-background-color; border: 1px solid $normal-border-color; border-radius: 2px; cursor: pointer; padding: 0px; initial-width: 40px; initial-height: 20px }
.switch-button-sub:disabled { border-color: $disabled-border-color }
.switch-button-sub .button { height: 100%; width: 50%; border-radius: 2px; filter: none }
.switch-button-sub .button:disabled { background: $disabled-background-color-start $disabled-background-color-end vertical; border-color: $disabled-border-color }
.switch-button-sub-extra { height: 0; width: 0; background-color: none; border: none; filter: none }
0% { pos: 0; background-color: $default-background-color }
100% { pos: 100; background-color: $selection-background-color-hover }
.switch-button-sub:selected { animation: switchAnimateSelected 0.2s ease 0s 1 }
.switch-button-sub:unselected { animation: switchAnimateSelected 0.2s ease 0s 1 reverse backwards }
.circle-switch .switch-button-sub { border: none; filter: none; background-color: none; border-radius: 2px; cursor: pointer; padding: 0px; initial-height: 20px; initial-width: 40px }
.circle-switch .switch-button-sub-extra { height: 14px; width: 100%; background-color: $default-background-color; border: 1px solid $normal-border-color; vertical-align: center; border-radius: 10px; filter: $normal-inner-shadow }
.circle-switch .switch-button-sub-extra:disabled { border-color: $disabled-border-color }
.circle-switch .switch-button-sub .button { width: 20px; height: 20px; border-radius: 50px }
0% { pos: 0 }
100% { pos: 100 }
.circle-switch .switch-button-sub:selected { animation: switchAnimateSelectedCircle 0.2s ease 0s 1 }
.circle-switch .switch-button-sub:unselected { animation: switchAnimateSelectedCircle 0.2s ease 0s 1 reverse backwards }
0% { background-color: $default-background-color }
100% { background-color: $selection-background-color }
.circle-switch .switch-button-sub-extra:selected { animation: switchAnimateExtraSelectedCircle 0.2s ease 0s 1 }
.circle-switch .switch-button-sub-extra:unselected { animation: switchAnimateExtraSelectedCircle 0.2s ease 0s 1 reverse backwards }
.pill-switch .switch-button-sub { border-radius: 20px; initial-width: 40px; initial-height: 20px; padding: 0px; background-color: $default-background-color; border: 1px solid $normal-border-color; cursor: pointer; filter: $normal-inner-shadow }
.pill-switch .switch-button-sub:disabled { border-color: $disabled-border-color }
.pill-switch .switch-button-sub .button { border-radius: 50px; width: 20px; height: 20px; filter: none }
.pill-switch .switch-button-sub-extra { height: 0; width: 0; background-color: none; border: none; filter: none }
0% { pos: 0; background-color: $default-background-color }
100% { pos: 100; background-color: $selection-background-color }
.pill-switch .switch-button-sub:selected { animation: switchAnimateSelectedPill 0.2s ease 0s 1 }
.pill-switch .switch-button-sub:unselected { animation: switchAnimateSelectedPill 0.2s ease 0s 1 reverse backwards }
```

### tableview
```css
.header { width: auto; height: auto; spacing: 0 }
.header .column { border-radius: 0; icon-position: far-right; border-left-width: 0; text-align: left; padding: 6px; border-color: $normal-border-color }
.header .column.last { border-right-width: 0 }
.column.sortable { icon: $arrow-up-down; icon-position: far-right }
.column.sort-asc { icon: $sort-asc }
.column.sort-desc { icon: $sort-desc }
.tableview { spacing: 0 }
.tableview .tableview-contents { spacing: 0; width: 100%; padding: 0px }
.tableview .even { background-color: $tertiary-background-color; cursor: pointer }
.tableview .odd { background-color: $solid-background-color-alt; cursor: pointer }
.tableview .compounditemrenderer { spacing: 1px }
.tableview .compounditemrenderer > .itemrenderer { height: auto; padding: 6px }
.tableview .even:hover { background-color: $selection-background-color-hover }
.tableview .odd:hover { background-color: $selection-background-color-hover }
.tableview .compounditemrenderer .label { color: $normal-text-color }
.tableview:disabled .label { color: $disabled-text-color }
.tableview .compounditemrenderer:selected { background-color: $selection-background-color; color: $selection-text-color }
.tableview .compounditemrenderer:selected .label { color: $selection-text-color }
```

### tabs
```css
.tabbar { padding-left: 0px; padding-right: 0px; height: auto; width: auto; border-bottom-width: 1px; border-bottom-color: $normal-border-color; border-top-width: 0px; clip: true; spacing: 8px }
.tabbar > .tabbar-contents { border: none; border-bottom-width: 1px; border-bottom-color: $normal-border-color; spacing: 0 }
.tabbar-button { border-radius: 0px; background: $solid-background-color-down $solid-background-color-down vertical; padding: 7px 8px; vertical-align: bottom; border-left-width: 0px; cursor: pointer; icon-position: far-left }
.tabbar-button .icon { pointer-events: none }
.tabbar-button.first { border-left-width: 1px }
.tabbar-button:hover { background: $solid-background-color $solid-background-color vertical; border-color: $normal-border-color }
.tabbar-button:down { border: 1px solid $normal-border-color }
.tabbar-button:active { border-top: 1px solid $normal-border-color; border-right: 1px solid $normal-border-color; border-bottom: 1px solid $normal-border-color; border-left-color: $normal-border-color; border-left-width: 0px; border-top: 2px solid $accent-gradient-start }
.tabbar-button-selected.first:active { border-left-width: 1px }
.tabbar-button-selected { border-radius: 0px; border-bottom-width: 1px; border-bottom-color: $secondary-background-color; background-color: $secondary-background-color; border-left-width: 0px; border-top: 2px solid $accent-color }
.tabbar-button-selected.first { border-left-width: 1px }
.tabbar-button-selected:active { border-bottom-color: $secondary-background-color }
.tabbar-scroll-left { icon: $arrow-left; border-radius: 0; padding: 5px; margin-left: 2px }
.tabbar-scroll-right { icon: $arrow-right; border-radius: 0; padding: 5px; margin-left: 3px }
.tabbar-filler-left { width: 1px; background-color: $normal-border-color }
.tabbar-filler-right { width: 1px; background-color: $normal-border-color }
.tabbar-button-selected .label {  }
.tabbar-button-selected .icon {  }
.tabbar-button .tab-close-button { resource: $close; vertical-align: "center"; cursor: "pointer"; pointer-events: true; padding: 3px; border-radius: 2px }
.tabbar-button .tab-close-button:hover { resource: $close-hover; background-color: $selection-background-color }
.tabbar .tabbar-button:disabled { border-color: $normal-border-color }
.tabbar .tabbar-button-selected:disabled { border-color: $normal-border-color; border-bottom-color: $secondary-background-color }
.tabbar:bottom { padding-left: 0px; padding-right: 0px; height: auto; width: auto; border-bottom-width: 0px; border-top-width: 1px; border-top-color: $normal-border-color; clip: true }
.tabbar:bottom .tabbar-contents { border: none; border-bottom-width: 0px; border-top-width: 1px; border-top-color: $normal-border-color; spacing: 0 }
.tabbar-button:bottom { vertical-align: top; border-left-width: 0px }
.tabbar-button.first { border-left-width: 1px }
.tabbar-button-selected:bottom { border-radius: 0px; border: 1px solid $normal-border-color; border-top-width: 1px; border-top-color: $secondary-background-color; background-color: $secondary-background-color; border-left-width: 0px; border-bottom: 2px solid $accent-color }
.tabbar:bottom .tabbar-button:active { border-bottom: 2px solid $accent-color; border-right: 1px solid $normal-border-color; border-top: 1px solid $normal-border-color; border-left-color: $normal-border-color }
.tabbar:bottom .tabbar-button-selected:active { border-top-color: $secondary-background-color }
.tabbar-button-selected.first { border-left-width: 1px }
.tabbar:bottom .tabbar-button-selected:disabled { border-color: $disabled-border-color; border-top-color: $secondary-background-color }
.rounded-tabs .tabbar-button.first { border-top-left-radius: 4px }
.rounded-tabs .tabbar-button.last { border-top-right-radius: 4px }
.rounded-tabs .tabbar:bottom .tabbar-button { border-top-left-radius: 0px; border-top-right-radius: 0px }
.rounded-tabs .tabbar:bottom .tabbar-button.first { border-bottom-left-radius: 4px }
.rounded-tabs .tabbar:bottom .tabbar-button.last { border-bottom-right-radius: 4px }
.rounded-tabs .tabbar .tabbar-scroll-left { border-top-left-radius: 3px; border-bottom-left-radius: 3px }
.rounded-tabs .tabbar .tabbar-scroll-right { border-top-right-radius: 3px; border-bottom-right-radius: 3px }
.tabview { border: none; width: auto; height: auto }
.tabview > .tabview-tabs { margin-top: 1px }
.tabview:bottom > .tabview-tabs { margin-top: 0px }
.tabview > .tabview-content { border: $normal-border-size solid $normal-border-color; padding: 8px; background-color: $secondary-background-color }
.tabview-content:disabled { border-color: $disabled-border-color }
.tabview.no-padding > .tabview-content { padding: 0px }
.tabview.no-border > .tabview-content { border: none }
.collapsible-labels .tabbar-button .label { hidden: true }
.collapsible-labels .tabbar-button-selected .label { hidden: false }
.full-width-buttons .tabbar-button, .full-width-buttons .tabbar > .tabbar-contents { width: 100% }
.tabview.flat-tabs .tabview-content { border: none }
.tabbar.flat-tabs .tabbar-button, .tabview.flat-tabs > .tabbar .tabbar-button { background-color: none; border: none; filter: none }
.tabbar.flat-tabs .tabbar-button-selected, .tabview.flat-tabs > .tabbar .tabbar-button-selected { border-none: none; border-bottom: 1px solid $accent-color; color: $accent-color-darker }
.tabbar.flat-tabs:bottom .tabbar-button-selected, .tabview.flat-tabs > .tabbar:bottom .tabbar-button-selected { border-top: 1px solid $accent-color; border-bottom: none; color: $accent-color-darker }
.tabview.pill-tabs .tabview-content { border: none }
.tabbar.pill-tabs, .tabview.pill-tabs > .tabbar { background-color: $solid-background-color-down; padding: 5px }
.tabbar.pill-tabs .tabbar-contents, .tabview.pill-tabs > .tabbar .tabbar-contents { border: none; spacing: 5px }
.tabbar.pill-tabs .tabbar-button, .tabview.pill-tabs > .tabbar .tabbar-button { background-color: none; border: none; filter: none; border-radius: 5px; color: $down-text-color }
.tabbar.pill-tabs .tabbar-button-selected, .tabview.pill-tabs > .tabbar .tabbar-button-selected { background-color: $hover-background-color-end; color: $accent-color-darker }
```

### textinputs
```css
.textfield { background-color: $tertiary-background-color; color: $normal-text-color; border: 1px solid $normal-border-color; border-radius: 2px; padding: 6px 8px; filter: $normal-inner-shadow; initial-width: 150px; height: auto; spacing: 5px; icon-position: right; content-type: auto }
.textfield.required-value { background-color: $warning-background-color-start; border-color: $warning-border-color }
.textfield.invalid-value { background-color: $error-background-color-start; border-color: $error-border-color }
.textfield.valid-value { background-color: $success-background-color-start; border-color: $success-border-color }
.textfield:active { border: 1px solid $accent-color }
.textfield:empty { color: $lighter-text-color }
.textfield.no-border { border: none; filter: none }
.textfield:disabled { border-color: $disabled-border-color; color: $disabled-text-color }
.textfield .decorator { padding: 0px 8px; background: $normal-background-color-start $normal-background-color-end vertical; border-radius: $normal-border-radius; border-top-left-radius: 0px; border-bottom-left-radius: 0px; border-left: $normal-border-size solid $normal-border-color; include-in-layout: false }
.textfield .decorator .image { vertical-align: center; margin-top: -1px }
.textfield.no-background { background-color: none }
.textfield.no-padding { padding: 0 }
.textarea { color: $normal-text-color; border: 1px solid $normal-border-color; border-radius: 2px; padding: 2px 5px; padding-bottom: 4px; filter: $normal-inner-shadow; background-color: $tertiary-background-color; initial-width: 150px; initial-height: 100px; content-type: auto; icon-position: right; spacing: 5px }
.textarea.required-value { background-color: $warning-background-color-start; border-color: $warning-border-color }
.textarea.invalid-value { background-color: $error-background-color-start; border-color: $error-border-color }
.textarea.valid-value { background-color: $success-background-color-start; border-color: $success-border-color }
.textarea:active { border: 1px solid $accent-color }
.textarea:empty { color: $lighter-text-color }
.textarea:disabled { border-color: $disabled-border-color; color: $disabled-text-color }
.textarea .decorator { padding: 0px 8px; background: $normal-background-color-start $normal-background-color-end vertical; border-radius: $normal-border-radius; border-top-left-radius: 0px; border-bottom-left-radius: 0px; border-left: $normal-border-size solid $normal-border-color; include-in-layout: false }
.textarea .decorator .image { vertical-align: center; margin-top: -1px }
.textarea.no-border { border: none; filter: none }
.textarea.no-background { background-color: none }
.textarea.no-padding { padding: 0 }
```

### tooltips
```css
.tooltip { background-color: $tooltip-background-color; border: 1px solid $normal-border-color; filter: drop-shadow(1, 45, #000000, 0.05, 6, 1, 30, 35, false); border-radius: 2px; padding: 4px 5px; margin-left: 0px; margin-top: 30px }
```

### treeviews
```css
.treeview .scrollview-contents { spacing: 0 }
.treeviewnode { spacing: 0 }
.treeviewnode .itemrenderer { width: auto; padding: 5px; border-radius: 2px; cursor: pointer }
.treeview .itemrenderer:hover { background-color: $selection-background-color-hover }
.treeview .itemrenderer:node-selected { background-color: $selection-background-color }
.treeview .itemrenderer:node-selected .label { color: $selection-text-color }
.treeviewnode .basic-renderer-container { width: auto }
.treeviewnode .basic-renderer-label { width: auto }
.treenode-container { spacing: 0 }
.treenode-child-container { padding-left: 16px; spacing: 0 }
.treenode-expand-collapse-icon { resource: $blank; cursor: none; vertical-align: center }
.treenode-expand-collapse-icon.node-expanded { resource: $collapsed; cursor: pointer }
.treenode-expand-collapse-icon.node-collapsed { resource: $expanded; cursor: pointer }
.treeview.full-width .itemrenderer { width: 100% }
.treeview.full-width .scrollview-contents { width: 100% }
.treeview.full-width .treeviewnode { width: 100% }
.treeview.full-width .treenode-container { width: 100% }
.treeview.full-width .treenode-child-container { width: 100% }
.treeview.full-width .basic-renderer-container { width: 100% }
.treeview.full-width .treenode-container #text { width: 100% }
```

### windows
```css
.window-manager-container { background-color: $solid-background-color-alt; clip: true }
.window-container { padding: 5px; background-color: none; border-radius: 4px }
.window-container.window-maximized { padding: 0 }
.window { border: 1px solid $normal-border-color; filter: $dialog-shadow; border-radius: 4px; width: auto; height: auto; background-color: $default-background-color; padding: 2px; spacing: 0px }
.window.window-active { filter: $dialog-shadow }
.window.window-maximized { border: none; border-radius: none; padding: 0px }
.window-content { padding: 10px; clip: true }
.no-padding .window-content { padding: 0px }
.window-title { padding: 10px; background-color: $solid-background-color; border: none; border-top-left-radius: 2px; border-top-right-radius: 2px }
.window.window-active .window-title { background-color: $accent-color-lighter }
.window-title .label { width: 100%; vertical-align: center; color: $dialog-title-color; vertical-align: "center" }
.window.window-active .window-title .label { color: $accent-color-darker }
.window-footer { width: 100%; padding: 10px; background-color: $solid-background-color; border: none; border-bottom-left-radius: 2px; border-bottom-right-radius: 2px }
.window.window-active .window-footer { background-color: $accent-color-lighter }
.window #windowCloseButton { resource: $close; vertical-align: "center"; cursor: "pointer"; pointer-events: true; padding: 3px; border-radius: 2px }
.window #windowCloseButton:hover { resource: $close-hover; background-color: $selection-background-color }
.window #windowCollapseButton { resource: $collapse; vertical-align: "center"; cursor: "pointer"; pointer-events: true; padding: 3px; border-radius: 2px }
.window #windowCollapseButton:hover { resource: $collapse-hover; background-color: $selection-background-color }
.window #windowMinimizeButton { resource: $minimize; vertical-align: "center"; cursor: "pointer"; pointer-events: true; padding: 3px; border-radius: 2px }
.window #windowMinimizeButton:hover { resource: $minimize-hover; background-color: $selection-background-color }
.window #windowMaximizeButton { resource: $maximize; vertical-align: "center"; cursor: "pointer"; pointer-events: true; padding: 3px; border-radius: 2px }
.window #windowMaximizeButton:hover { resource: $maximize-hover; background-color: $selection-background-color }
.window #windowMaximizeButton.restore { resource: $restore }
.window #windowMaximizeButton.restore:hover { resource: $restore-hover; background-color: $selection-background-color }
.window.size-nw { border: 1px solid $normal-border-color; border-left-color: $accent-color; border-top-color: $accent-color; border-left-width: 2px; border-top-width: 2px }
.window.size-n { border: 1px solid $normal-border-color; border-top-color: $accent-color; border-top-width: 2px }
.window.size-ne { border: 1px solid $normal-border-color; border-right-color: $accent-color; border-top-color: $accent-color; border-right-width: 2px; border-top-width: 2px }
.window.size-w { border: 1px solid $normal-border-color; border-left-color: $accent-color; border-left-width: 2px }
.window.size-e { border: 1px solid $normal-border-color; border-right-color: $accent-color; border-right-width: 2px }
.window.size-sw { border: 1px solid $normal-border-color; border-left-color: $accent-color; border-bottom-color: $accent-color; border-left-width: 2px; border-bottom-width: 2px }
.window.size-s { border: 1px solid $normal-border-color; border-bottom-color: $accent-color; border-bottom-width: 2px }
.window.size-se { border: 1px solid $normal-border-color; border-right-color: $accent-color; border-bottom-color: $accent-color; border-right-width: 2px; border-bottom-width: 2px }
.window-list { border-top: 1px solid $normal-border-color; padding-top: 1px; background-color: $solid-background-color-alt; clip: true }
.window-list .button { height: 100%; border: none; border-radius: 0px; border-right: 1px solid $normal-border-color; padding: 7px 8px }
.window-list .button:down { background-color: $accent-color-lighter; color: $accent-color-darker }
.window-list .icon { pointer-events: none }
.window-list .window-list-close-button { resource: $close; vertical-align: "center"; cursor: "pointer"; pointer-events: true; padding: 3px; border-radius: 2px; margin-right: -3px }
.window-list .window-list-close-button:hover { resource: $close-hover; background-color: $selection-background-color }
```

## Dark theme (overrides on top of default)

### scrollbars
```css
.classic-scrolls .scroll, .scroll.classic-scrolls { background-color: #2c2f30; border: none }
.classic-scrolls .scroll .button, .scroll.classic-scrolls .button { background-color: #2c2f30; border: none }
.classic-scrolls .scroll .thumb, .scroll.classic-scrolls .thumb { background-color: #3d4042 }
.classic-scrolls .scroll .thumb:hover, .scroll.classic-scrolls .thumb:hover { background-color: #45484a }
.classic-scrolls .scroll .thumb:down, .scroll.classic-scrolls .thumb:down { background-color: #45484a }
.classic-scrolls .scroll .thumb:disabled, .scroll.classic-scrolls .thumb:disabled { background-color: #333738 }
.classic-scrolls .vertical-scroll .deinc, .vertical-scroll.classic-scrolls .deinc { icon: "haxeui-core/styles/shared/up-arrow-light.png" }
.classic-scrolls .vertical-scroll .deinc:down, .vertical-scroll.classic-scrolls .deinc:down { icon: "haxeui-core/styles/shared/up-arrow-bright.png" }
.classic-scrolls .vertical-scroll .inc, .vertical-scroll.classic-scrolls .inc { icon: "haxeui-core/styles/shared/down-arrow-light.png" }
.classic-scrolls .vertical-scroll .inc:down, .vertical-scroll.classic-scrolls .inc:down { icon: "haxeui-core/styles/shared/down-arrow-bright.png" }
.classic-scrolls .horizontal-scroll .deinc, .horizontal-scroll.classic-scrolls .deinc { icon: "haxeui-core/styles/shared/left-arrow-light.png" }
.classic-scrolls .horizontal-scroll .deinc:down, .horizontal-scroll.classic-scrolls .deinc:down { icon: "haxeui-core/styles/shared/left-arrow-bright.png" }
.classic-scrolls .horizontal-scroll .inc, .horizontal-scroll.classic-scrolls .inc { icon: "haxeui-core/styles/shared/right-arrow-light.png" }
.classic-scrolls .horizontal-scroll .inc:down, .horizontal-scroll.classic-scrolls .inc:down { icon: "haxeui-core/styles/shared/right-arrow-bright.png" }
```

## Theme variables
**default** (`$name`): normal-background-color-start=`#fdfdfd`, normal-background-color-end=`#f6f6f6`, normal-border-color=`#d2d2d2`, normal-text-color=`#777777`, normal-border-size=`1px`, normal-border-radius=`2px`, normal-inner-shadow=`drop-shadow(1, 45, #888888, 0.1, 1, 1, 1, 3, true)`, hover-background-color-start=`#f2f2f2`, hover-background-color-end=`#e1e1e1`, hover-text-color=`#444444`, hover-border-color=`#c0c0c0`, down-background-color-start=`#e6e6e6`, down-background-color-end=`#cccccc`, down-text-color=`#444444`, down-border-color=`#b3b3b3`, disabled-background-color-start=`#fdfdfd`, disabled-background-color-end=`#f6f6f6`, disabled-text-color=`#cccccc`, disabled-border-color=`#e4e4e4`, selection-background-color=`#b4cbe4`, selection-text-color=`#ffffff`, selection-background-color-hover=`#d9e5f2`, accent-color=`#83aad4`, accent-color-darker=`#407dbf`, accent-color-lighter=`#ecf2f9`, accent-gradient-start=`#98c4e6`, accent-gradient-end=`#549bde`, warning-border-color=`#ffd83f`, warning-background-color-start=`#fffbeb`, warning-background-color-end=`#fff8df`, error-border-color=`#f6a7a2`, error-background-color-start=`#fde9e8`, error-background-color-end=`#fbdcda`, success-border-color=`#53df9e`, success-background-color-start=`#e9fbf3`, success-background-color-end=`#dcf8ec`, default-background-color=`#ffffff`, secondary-background-color=`#ffffff`, tertiary-background-color=`#ffffff`, solid-background-color=`#f6f6f6`, solid-background-color-alt=`#fafafa`, solid-background-color-hover=`#fcfcfc`, solid-background-color-down=`#f0f0f0`, solid-background-color-disabled=`#fefefe`, lighter-text-color=`#a0a0a0`, error-background-color=`#ffdddd`, error-text-color=`#ff0000`, modal-background-color=`#ffffff`, scrollbar-background-color=`#f0f0f0`, scrollbar-button-color=`#d6d6d6`, contrast-background-color=`#ffffff`, dialog-title-color=`#aaaaaa`, tooltip-background-color=`#fffff8`, dialog-shadow=`drop-shadow(1, 45, #888888, 0.2, 30, 2, 1, 3, false)`, menu-shadow=`drop-shadow(2, 45, #888888, 0.1, 4, 1, 30, 35, false)`, arrow-left=`haxeui-core/styles/shared/left-arrow-blue.png`, arrow-right=`haxeui-core/styles/shared/right-arrow-blue.png`, arrow-up=`haxeui-core/styles/shared/up-arrow-blue.png`, arrow-down=`haxeui-core/styles/shared/down-arrow-blue.png`, arrow-right-square=`haxeui-core/styles/shared/right-arrow-square-blue.png`, arrow-down-square=`haxeui-core/styles/shared/down-arrow-square-blue.png`, close=`haxeui-core/styles/shared/close-button-blue.png`, close-hover=`haxeui-core/styles/shared/close-button-white.png`, minimize=`haxeui-core/styles/shared/minimize-button-blue.png`, minimize-hover=`haxeui-core/styles/shared/minimize-button-white.png`, maximize=`haxeui-core/styles/shared/maximize-button-blue.png`, maximize-hover=`haxeui-core/styles/shared/maximize-button-white.png`, restore=`haxeui-core/styles/shared/restore-button-blue.png`, restore-hover=`haxeui-core/styles/shared/restore-button-white.png`, collapse=`haxeui-core/styles/shared/window-collapse-blue.png`, collapse-hover=`haxeui-core/styles/shared/window-collapse-white.png`, expand=`haxeui-core/styles/shared/window-expand-blue.png`, expand-hover=`haxeui-core/styles/shared/window-expand-white.png`, check-selected=`haxeui-core/styles/shared/check-blue.png`, option-selected=`haxeui-core/styles/shared/option-blue.png`, arrow-up-down=`haxeui-core/styles/shared/sortable-arrows-blue.png`, sort-asc=`haxeui-core/styles/shared/sortable-asc-blue.png`, sort-desc=`haxeui-core/styles/shared/sortable-desc-blue.png`, blank=`haxeui-core/styles/shared/blank.png`, collapsed=`haxeui-core/styles/shared/expanded-blue.png`, expanded=`haxeui-core/styles/shared/collapsed-blue.png`, info-large=`haxeui-core/styles/shared/info-large.png`, question-large=`haxeui-core/styles/shared/help-large.png`, warning-large=`haxeui-core/styles/shared/warning-large.png`, error-large=`haxeui-core/styles/shared/error-large.png`, gripper-vertical=`haxeui-core/styles/shared/gripper-vertical.png`, gripper-horizontal=`haxeui-core/styles/shared/gripper-horizontal.png`, search=`haxeui-core/styles/shared/search.png`
