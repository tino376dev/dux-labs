---
name: customize
description: >-
  Decide where a package, app, or command belongs — dnf5 at build time,
  Homebrew, Flatpak, or ujust — and how each is validated. Use when adding
  or removing something from the image.
---

# Customize

## Where does it go?

| The thing is… | Put it in | Installed |
|---|---|---|
| A system package the image needs to boot or run | `build/20-packages-and-services.sh` | at build time |
| A CLI tool a user chooses to have | `custom/brew/default.Brewfile` | on demand, by the user |
| A GUI application | `custom/flatpaks/*.preinstall` | on first boot |
| A command that configures the system | `custom/ujust/*.just` | available from first login |
| A system file: unit, preset, tmpfiles.d | `custom/files/` | at build time |
| Per-user config for new accounts | `custom/config/` | at build time, into `/etc/skel` |

The dividing line is who decides and when: build time for what the image must
have, runtime for what the user chooses.

## By destination

### Build-time packages

`build/20-packages-and-services.sh`. Use `dnf5`, always with `-y`, and disable
any repository you enable. [build/README.md](../../../build/README.md) has the
phase map.

Prefer a package the base already ships. When a COPR is unavoidable,
`copr_install_isolated` enables and disables it for you.
Fedora packages the Qt 6 KImageFormats plugins as `kf6-kimageformats`.

### Homebrew

Add Homebrew formulae or Linux-compatible casks to `custom/brew/default.Brewfile`; the
`install-default-apps` recipe installs the complete list.
[custom/brew/README.md](../../../custom/brew/README.md) has the format.
If Homebrew reports that a formula moved to a cask, verify the cask provides
Linux artifacts before switching the declaration. Azure CLI is one such cask.
Formulae outside homebrew-core need a literal `tap` line and a fully qualified
name, e.g. `tap "databricks/tap"` with `brew "databricks/tap/databricks"`;
the bare name fails validation with "No available formula".
Homebrew also requires explicit trust for third-party formulae. Prefer
formula-scoped trust on the tap, e.g.
`tap "databricks/tap", trusted: { formula: "databricks" }`, over trusting the
entire tap. The validator accepts this literal hash and syncs it before
`brew info`; `trusted: true` on a `brew` line alone is not synced by the
taps-only validation pass. Existing images can use
`brew trust --formula databricks/tap/databricks` before retrying the bundle.
For Fedora's Bash, use `bash-completion@2`; Homebrew's unversioned
`bash-completion` targets Bash 3.2 and the newer formula requires shell setup.
On Linux, Homebrew also requires a system C compiler and development tools; a
Homebrew-installed `gcc` does not replace that host prerequisite. Put those
requirements in the image package phase when the image is expected to support
Homebrew source builds.

Desktop appearance integration also belongs in the image package phase:
`adw-gtk3-theme` and `qt6ct` are RPMs, not Flatpak application declarations.

SSH agent desktop prompts also need an image RPM: `openssh-askpass` provides
`/usr/libexec/openssh/ssh-askpass`. Without it, agent-backed security keys can
still request a touch, but cannot display the user-presence notification.

### Flatpak

Preinstall declarations in `custom/flatpaks/`. The app must exist on Flathub;
`just validate-flatpaks` checks.
[custom/flatpaks/README.md](../../../custom/flatpaks/README.md) has the format and
the first-boot behaviour.

### ujust

Recipes in `custom/ujust/`. No `dnf5` or `rpm` — the image is immutable.
[custom/ujust/README.md](../../../custom/ujust/README.md) has the recipe shape.

### System files and user config

`custom/files/` mirrors `/`; `custom/config/` seeds `/etc/skel/.config/`. Each
directory's README has the semantics.

## Removing something

The reverse of adding: delete the line or the file, then check nothing still
references it. A package removed from the package phase may still arrive as a
dependency or from an overlay; `bootc container lint` and the image build catch
the obvious cases.

## Validate

```bash
just validate-brewfiles
just validate-flatpaks
just check
just build
```

CI runs `validate-brewfiles`, `validate-flatpaks`, and `validate-justfiles` on
every pull request.
