# Dışa aktar works (12 Dec 2026)

The lead asked whether "Hepsini bir dosyaya al / Dışa aktar" does anything. It does.

- A tap writes the export copy in 1 to 26 ms (`time-export`, three calls per tap, because the share sheet asks for
  the item more than once) and opens the share sheet. The sheet shows "Offload verileri", Kopyala and Save to Files.
  See `verin_share_sheet.jpg`, taken by XCUITest on the sim.
- The earlier "nothing opens" came from the simulator panel's own taps and screenshots. Its taps reached the row: the
  file was written, as the devlog shows. But the out-of-process sheet never appeared in its screenshots. XCUITest's tap
  and screen capture show the sheet.
- New test: `SettingsBatchUITests.testExportWritesTheFileAndOpensTheShareSheet`.
  - It starts with no copy in tmp (new DEBUG launch flag `-removeExports`), taps the row and waits for the sheet's
    `ActivityListView` and its Save to Files.
  - It then relaunches to see the copy the tap wrote, and clears it.
  - The "looking writes no export" test also starts clean now.
- Still to see: the sheet on the phone, at the next install. The sheet's file icon is the generic grid, because
  `SharePreview` has no image. This is cosmetic: a later choice of whether to give it the app's mark.
