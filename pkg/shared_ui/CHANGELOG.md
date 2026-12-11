## 1.0.3

#### Fixes:

* `ElevatedButtonBase`, `OutlineButtonBase` and `IconButtonBase` keep one `Debounce` per button instead of one per class (`ButtonBase` is now a `HookWidget`). A tap on one button no longer drops a tap on another button of the same class within the debounce window, and a pending tap is cancelled when its button leaves the tree.

## 1.0.2

#### Fixes:

* Builds against core 3.0.0. `ElevatedButtonBase`, `OutlineButtonBase` and `IconButtonBase` each keep one `Debounce` per class and `TouchableWidget` one per state, so a button tap no longer cancels a debounced callback elsewhere in the app.

## 1.0.1

#### Fixes:

* Builds against core 2.0.0: `listenAndShowSnackBarOnError` drops its `FlavorEnum.dev` arm. Behaviour is unchanged.

## 1.0.0

#### What's new:

* First version