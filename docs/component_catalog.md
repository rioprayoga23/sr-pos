# SR-POS Component Catalog

Import the complete public design-system API from one entry point:

```dart
import 'package:sr_pos/core/design_system/design_system.dart';
```

| Family      | Public components                                                                                                                          |
| ----------- | ------------------------------------------------------------------------------------------------------------------------------------------ |
| Assets      | `SrIcon`, `SrImagePlaceholder`, `SrFilePicker`, `SrVideoPlaceholder`, `SrAvatar`                                                        |
| Informative | `SrBanner`, `SrToast`, `SrDialog`, `SrTooltip`, `SrBadge`                                                                                  |
| Control     | `SrButton`, `SrIconButton`, `SrContentSwitcher`, `SrActionSheet`, `SrFilter`, `SrTabs`                                                     |
| Input       | `SrCheckbox`, `SrRadio`, `SrToggle`, `SrStarRating`, `SrSlider`, `SrNumberInput`, `SrTextField`, `SrTextArea`, `SrDropdown`, `SrDatePickerField`, `SrSearchBar` |
| Navigation  | `SrTabBar`, `SrNavBar`                                                                                                                     |
| Content     | `SrTag`, `SrListItem`, `SrListTitle`, `SrDivider`, `SrCalendar`, `SrAccordion`, `SrCard`, `SrSummaryRow`                                    |
| Progress    | `SrProgressBar`, `SrPaginationDots`, `SrLoader`, `SrStepper`                                                                               |
| Chat        | `SrMessageBubble`, `SrMessageInput`                                                                                                        |
| Map         | `SrMap`, `SrLocationPin`                                                                                                                   |
| E-commerce  | `SrShoppingCartItem`                                                                                                                       |
| Device      | `SrOverlay`, `SrDeviceFrame`                                                                                                               |

The tablet Sale layout follows the shell and catalog composition from
`yosher-pos/pos-fe` while rendering with core components. The following
existing components expose `SrComponentSize.small` and `SrComponentSize.medium`
(`medium` remains the default): `SrButton`, `SrContentSwitcher`, `SrListItem`,
`SrDropdown`, `SrNumberInput`, `SrSearchBar`, `SrTextArea`, `SrTextField`,
`SrDatePickerField`, `SrRadio`, and `SrShoppingCartItem`. The small density is an assumption derived from the Sale
reference, not a claim about an extracted Figma variant; it reduces visual
padding while preserving the 48 px touch-target baseline.
`SrRadio` uses the small density for a 20 px visual indicator while keeping
the 48 px interaction target.
`SrToggle` labels use the `SrTypography.actionMedium` field-label role so
toggle groups align typographically with labeled form controls.
`SrAccordion` accepts the same small density for compact form sections and
supports a themed `subtitleWidget` when a summary needs mixed semantic colors.
Its header keeps the title and summary on one line, separated by a centered dot;
long content truncates before it can displace the expansion control.
Helper text on small input fields uses the `SrTypography.bodyExtraSmall` role
and aligns with the outer leading edge of its field.
Outlined input labels reserve `SrSpacing.space8` around the floating label so
the outline stays visually clear of the label text.
`SrTextField`, `SrTextArea`, `SrDropdown`, and `SrNumberInput` accept
`isRequired`. Required fields show an error-colored `*` after the label and
announce that they are required to assistive technology. The default is
`false`, so optional fields have no marker. Validation remains the
responsibility of the form or feature using the component.
`SrDropdown.compact` uses the smallest visual footprint for compact filter
controls; its menu can retain a wider intrinsic width so long options do not
truncate. Use the compact variant for dense filter rows where the surrounding
layout still provides adequate touch spacing.
`SrThousandsSeparatorInputFormatter` formats Indonesian number fields with
periods for thousands and commas for decimal fractions. It can be configured to
accept integers only.
`SrTextArea` uses the same empty-field label alignment as `SrTextField`; when
focused, its label and multiline content align to the top of the input area.
`SrDatePickerField` is a read-only, themed date input that returns a date-only
value and supports optional first and last selectable dates.
`SrFilePicker` renders an accessible image/file selection target with optional
image or filename preview; choosing and persisting files are injected by the
consuming feature. Its title and supporting copy use the input-value text role.
`SrSummaryRow` presents a label and value with optional supporting detail and a
trailing status. The detail wraps within the available mobile width while the
status remains aligned to the trailing edge.
The compact cart image uses a 64 × 64 px square surface so it nearly fills the
row height while keeping the lower edge aligned with the quantity controls.

Sale navigation starts expanded at 208 logical pixels (implementation
assumption) so labels remain visible in a more compact width; the toggle in the
top navigation collapses it to an 80-pixel icon rail, preserving the menu items
and their accessible names. Sidebar items begin directly below the app header
without a separate toggle row.

`SrButtonVariant.destructive` uses the semantic `ColorScheme.error` for its
label and icon while retaining the tertiary text-button layout and touch target.
Use it for destructive actions such as removing cart items or clearing an
order; disabled appearance remains controlled by the theme.

`SrButtonVariant.secondaryFilled` and `SrButtonVariant.destructiveFilled` add
filled semantic surfaces for compact action groups. The secondary action uses
`ColorScheme.secondaryContainer`; the destructive action uses
`ColorScheme.error`. Both retain the standard button sizing and touch target.

`SrNavBar` supports `titleActions` for icon actions placed inline after the
title and `titleTrailing` for content after those actions. Its existing `actions`
remain at the far edge of the bar.

`SrListItemSelectedStyle.primary` is available when a selected navigation row
needs the solid brand-blue surface shown in the Sale reference. It uses the
shared medium radius; the existing `subtle` selected style remains the default.
`SrListItemDensity.compact` reduces a small list item's minimum height to 44 px;
the standard small density retains the 48 px minimum touch target.
`SrCardContentAlignment.center` centers card copy and supporting content; the
default `start` alignment preserves leading-edge alignment.
`SrCard` accepts an optional themed mouse cursor for cards whose interaction is
provided by a surrounding action surface.
`SrCardVisualKind.iconOnly` shows a compact, unboxed icon above the card copy;
`icon` retains the standard tinted icon tile.
`SrCard.selected` adds a primary outline and check indicator, and
`onLongPress` supports entering a multi-selection flow.
`SrCard.enabled` disables its interactions, uses the forbidden pointer cursor,
and applies the shared disabled-content emphasis to the complete card.
When a `SrListItem` has a leading icon and an empty title, the icon is centered
across the row for icon-rail navigation; `semanticLabel` can preserve its
accessible name.

`SrDialog` keeps its title and actions while accepting arbitrary body `children`.
Its compact layout uses 16 px outer horizontal insets to preserve usable content
width on mobile; the standard layout retains 40 px insets.
It can render an accessible close affordance with `onClose`, use compact spacing,
place a `titleTrailing` control beside the title, and accept a per-dialog
`maxWidth`. Its body scrolls when available height is limited, keeping the
title and actions visible while the keyboard is open.
`showSrDialog` keeps only the top dialog visible in a nested flow. Closing the
top dialog restores the previous one. Use `closeSrDialog` for dialog actions
so save, cancel, close, backdrop dismissal, and system back preserve the stack.
`SrDialogActionLayout.horizontal` can place
three actions in equal columns; `vertical` stacks actions, while `automatic`
gives one action the full width, keeps two actions horizontal, and stacks three.
Each action can choose a core component size and an optional leading icon. The
default maximum width remains 640 logical pixels (assumption) on wide layouts.
`SrDeleteConfirmationDialog` and `showSrDeleteConfirmationDialog` provide a
compact shared confirmation flow for destructive delete actions. The default
confirm action is “Ya, Hapus”, uses the destructive filled button, and caps the
dialog at 400 logical pixels (assumption).

`SrIconButton` provides a circular icon-only action with a 48 px minimum touch
target. Its primary and destructive variants use the corresponding semantic
container and foreground colors. `compact` uses a 24 px icon surface and a
32 px interaction target for tightly placed contextual actions. An optional
tooltip message and trigger mode support contextual help with a 240 px maximum
width and a separate accessible label.

`SrToast` is a compact, top-center notification with semantic tone variants
(`neutral`, `info`, `success`, `warning`, and `error`). `showSrToast` accepts an
optional title, supporting message, core-composed content, action, and dismiss
control so the same component can present short confirmations or richer status
updates. Its compact default composition uses a semantic container and border,
a solid rounded icon tile, one concise high-contrast message, and a trailing
dismiss action. Status glyphs use the same outlined Material icon family as
navigation and sit directly on their semantic tile, giving every tone the same
clean silhouette and breathing room.
`SrComponentSize.small` is the default at every viewport width, from phones and
tablets to laptops and large displays. It uses a 32-pixel icon tile,
12-pixel message, 48-pixel row height, and a 320-pixel maximum reading width,
while preserving the 48-pixel dismiss target. A caller may explicitly request
the medium variant. Toasts remain top-centered, capped in width, and respect
safe-area insets.

Feature-specific compositions remain inside their feature. For example,
`ProductGridCard` composes `SrCard` and `SrImagePlaceholder` without becoming a
global design-system primitive. Sale's `SaleOrderList` composes
`SrShoppingCartItem` with a centered, floating scroll-to-bottom affordance that
appears only while more order items remain below the current position. The
compact quantity controls and floating arrow have a 32 px visual surface within
a 48 px touch target.
In the small cart-item layout, the item name stays left and its per-item label
aligns to the right edge of the same row; long labels truncate independently.
