English | [Türkçe](README-TR.md)

# LEN2 AutoLISP

An AutoLISP command for AutoCAD that lengthens or shortens open 2D objects at both ends in one step.

## Features

* Works on many objects at once, using a normal selection
* Positive values lengthen, negative values shorten
* Arc segments and elliptical arcs follow their own curve
* Arcs and elliptical arcs that close their gap become circles and full ellipses
* Shortening a polyline removes end segments that are too short and continues on the next one
* Remembers the last distance during the session
* Runs as a single undo step

## Supported Objects

| Object | Notes |
| --- | --- |
| `LINE` | Both endpoints must have the same Z value |
| `ARC` | Becomes a `CIRCLE` when the extension closes it |
| `ELLIPSE` | Elliptical arcs only. Becomes a full ellipse when the extension closes it |
| `LWPOLYLINE` | Open polylines, including arc segments |
| `POLYLINE` | Open 2D polylines without curve fit or spline fit |

Splines, closed polylines, full ellipses, 3D polylines, meshes and objects on locked layers are not processed.

## Installation

1. Download `LEN2.lsp`.
2. In AutoCAD, run `APPLOAD` and select the file.
3. To load it in every session, add it to the **Startup Suite** in the same dialog.

## Usage

1. Type `LEN2`.
2. Enter the distance, or press Enter to accept the value shown in angle brackets. The initial value is 3.
3. Select the objects and press Enter.

The distance applies to **each end**, so a value of `5` changes the total length by 10. A value of `-5` shortens the object by 10.

## Behavior Notes

**Closing arcs.** If twice the distance is equal to or larger than the remaining gap, the object closes and the excess is ignored. An arc is replaced by a new circle with the same properties, so its handle changes.

**Arc segments in polylines.** If lengthening would take an end arc segment to 360 degrees or more, the whole polyline is skipped.

**Shortening.** An object that is too short for the requested value is left unchanged. For polylines the length is measured along the path, and removed segments take their vertices with them.

**2D polylines.** When shortening removes a vertex from an old style `POLYLINE`, the object is recreated and its handle changes.

**Recreated objects.** When an arc becomes a circle, or a 2D polyline is recreated, extension dictionary data and associative dimensions or hatches linked to the original may be lost.

**Variable width.** Widths are not recalculated on trimmed segments. Tapered ends, such as arrowheads, may change shape or disappear.

## Requirements

AutoCAD 2015 or later with AutoLISP support.

## Author

Mesut Akcan

* Blog: [mesutakcan.blogspot.com](https://mesutakcan.blogspot.com)
* GitHub: [github.com/mesutakcan](https://github.com/mesutakcan)
* Youtube: [youtube.com/mesutakcan](https://youtube.com/mesutakcan)
