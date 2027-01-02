# Project Starfall

**Your firepower is your lifeline.**

Project Starfall is a fast-paced arcade space shooter where every upgrade makes your ship stronger and every hit can take that power away. Fight through hostile fleets, recover enemy technology, build your ideal fighter and master the art of knowing what to shoot, when to dodge and when to strike back.

**Built as a fully AI-driven game development project, guided by human design decisions and playtesting.**

## What makes Starfall different?

- **Survive by upgrading.** Collect weapon power-ups, build up passive shields and fight to keep your hard-earned firepower.
- **Recover enemy technology.** Discover and equip distinct primary weapons, secondaries and utilities. Adapt your build to the threats ahead.
- **Six distinct sectors.** Face 24 enemy types, coordinated formations, armor, gravity hazards and multi-part flagships. Encounter layouts vary by build and seed.
- **Four ways to play.** Progress through the campaign, replay unlocked sectors, or test your skills in Expert, Bullet Hell and Expert Bullet Hell.

## Play

Starfall is in active development. Download the [verified RC7 L42 Cyclic Windows playtest](https://github.com/mmilja/project-starfall/releases/tag/rc7-l42-cyclic-ce59c95793b1) or see [exact build and qualification evidence](docs/Windows-Candidates.md). These are prerelease playtests, not final balance or stable releases.

To play from source:

1. Clone this repository.
2. Install **Godot 4.7.2 stable** and import [game/project.godot](game/project.godot).
3. Press **F5** to launch the ordinary Core game.

The ordinary editor launch does not activate the isolated L42 Cyclic campaign or the later certified-encounter export. Use the published Windows candidate for the cyclic playtest. It has two verified layouts per sector and mode. An eligible combat Retry excludes the preceding layout. Later engineering changes on main are tracked separately. See [build identities and verification](docs/design/CURRENT.md#current-build-identities-and-evidence).

Move with the mouse or A/D, fire your primary weapon with left click or Space, and use your secondary with right click or X. Shields are collected, not activated.

## Contribute

Ideas, bug reports, playtest feedback and focused contributions are welcome.

- Check the [known issues and open goals](docs/design/CURRENT.md#known-issues-and-open-goals), the [open issues](https://github.com/mmilja/project-starfall/issues) or propose an improvement. The [contribution guide](CONTRIBUTING.md#project-license-status) explains the pending project license decision.
- For bugs, include the build or commit, sector, mode and steps to reproduce.
- Fork the repository, create a focused branch, test your change and open a pull request.
- Read the [contribution guide](CONTRIBUTING.md) for development and testing instructions.

## Development

- [Documentation index](docs/README.md) · [Current design decisions](docs/design/CURRENT.md)
- [Balance and verification evidence](docs/design/evidence/README.md) · [Art and audio direction](docs/art/README.md)
