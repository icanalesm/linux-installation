# Linux Installation

Personal guides (instructions and notes) for installing and configuring Linux-based systems.

[View online](https://icanalesm.github.io/linux-installation/)

## Editing

The guides are written in Markdown. GitHub Pages converts them to HTML with Jekyll when changes are
pushed (see `_config.yml` and `_layouts/default.html`), so `foo.md` is served as `foo.html`. Link
to other guides with their `.md` path; the links are converted to `.html` on the site.

To show a code block as the content of a file, put the file path on the line before the block:

````
{: data-file="/etc/vconsole.conf"}
```
KEYMAP=<map>
```
````
