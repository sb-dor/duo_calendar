# Duo Calendar

A test calendar app in Flutter for iPhone Duo, regular phones and tablets.

<p>
  <img src="docs/duo-open.png" height="240" alt="Open iPhone Duo: month on the left, three days on the right">
  <img src="docs/duo-closed.png" height="240" alt="Closed iPhone Duo: three days in one column">
  <img src="docs/duo-closed-side.png" height="240" alt="Closed iPhone Duo on its side: controls beside the grid">
</p>

- Month, 3 days and Day views, with events, tasks and habits.
- The layout follows the window size: one column, controls beside the grid, or two panes around the fold.
- Sample data only. It is kept in memory and resets on restart.

## Run

```bash
flutter run
```

To try different screen sizes on a Mac:

```bash
flutter run -t lib/main_preview.dart -d macos
```

To run on an iPhone Duo, build with Xcode 27.1 or later.
