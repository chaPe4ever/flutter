## 1.0.2

#### Fixes:

* Builds against core 3.0.0. `ElevatedButtonBase`, `OutlineButtonBase` and `IconButtonBase` each keep one `Debounce` per class and `TouchableWidget` one per state, so a button tap no longer cancels a debounced callback elsewhere in the app.

## 1.0.1

#### Fixes:

* Builds against core 2.0.0: `listenAndShowSnackBarOnError` drops its `FlavorEnum.dev` arm. Behaviour is unchanged.

## 1.0.0

#### What's new:

* First version