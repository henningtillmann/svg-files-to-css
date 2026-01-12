# SVG Files To CSS

A small shell script that converts multiple SVG files into CSS classes using base64-encoded data URIs.

## What it does

- Scans a directory for `.svg` files (non-recursive)
- Generates a CSS class per file:
  - `.icon-<filename>`
- Each class contains a `background-image` with a `data:image/svg+xml;base64,...` URL

## Output modes

### Default (compact)

By default, the script emits a shared base class `.icon` that contains common properties:

- `background-repeat: no-repeat`
- `background-size: contain`
- `display: inline-block`
- `width: 1em`
- `height: 1em`

Each generated `.icon-...` class only contains the `background-image`.

Usage example:

```bash
./svg_files_to_css.sh ./svgs
```

Apply both classes in HTML:

```html
<span class="icon icon-my-icon"></span>
```

### Verbose (`--verbose`)

With `--verbose`, the script outputs all properties in every `.icon-...` class (no shared base class is generated).

Usage example:

```bash
./svg_files_to_css.sh --verbose ./svgs ./icons.css
```

## Requirements

- macOS or Linux
- Standard command line tools: `find`, `base64`, `sed`, `tr`

## Usage

If an output file is provided, CSS is written to that file:

```bash
chmod +x svg_files_to_css.sh
./svg_files_to_css.sh ./svgs ./icons.css
```

If no output file is provided, CSS is written to stdout:

```bash
./svg_files_to_css.sh ./svgs 
```

Note: progress logs are written to stderr, so redirecting stdout is safe.

## Class name normalization

Class names are created from filenames and normalized:
- converted to lower-case
- characters outside `[a-z0-9_-]` are replaced with `-`
- multiple dashes are collapsed

Example:

```
"My Icon (Final).svg"  ->  .icon-my-icon-final
```

## License

This project is licensed under the MIT License. See the `LICENSE` file for details.