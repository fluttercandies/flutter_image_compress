# CONTRIBUTING

Please submit changes to the main branch, and make sure your code is willing to comply with MIT style.

## About development

The repo is managed by [melos][] and [pub workspaces][]. Working in the repo needs Dart 3.9 or newer (Flutter 3.35 or newer), because the workspace root depends on Melos 8. This only applies to the repo: the published packages keep their own, lower SDK constraints in their `pubspec.yaml` files.

You need to install melos first.

```bash
dart pub global activate melos
```

Then you can run `melos bootstrap` to init the repo and get all dependencies.

```bash
melos bootstrap
```

Melos is also a dev dependency of the workspace, so `dart run melos <command>` works without a global installation.

### Upgrading a checkout bootstrapped with Melos 6

Before the repo used pub workspaces, `melos bootstrap` linked the packages to each other by generating an untracked `pubspec_overrides.yaml` file in each package. A pub workspace resolves the packages from the repo by itself, and pub refuses to resolve while those generated overrides are left:

```text
Cannot override workspace packages.
```

Melos 8.11.1 and newer remove them when you bootstrap, so update your global Melos and bootstrap again:

```bash
dart pub global activate melos
melos bootstrap
```

Only the overrides that Melos generated are removed (the ones listed in the file's `# melos_managed_dependency_overrides` comment). Overrides that you added yourself are kept, and a file is only deleted when nothing is left in it. The old per-package `pubspec.lock` files are removed by pub when it resolves the workspace.

[melos]: https://melos.invertase.dev
[pub workspaces]: https://dart.dev/tools/pub/workspaces

## About document

### About README

All packages use the same README file.

All changes need to be put into the README in the root directory and the `melos run cp_files` command needs to be run to synchronize the documentation.

### About CHANGELOG

The CHANGELOG for each package will use `melos` to manage it.

Please don't change CHANGELOG manually.

All changes will read from the git commit log and automatically generate the CHANGELOG.

Admins can use `melos version` to generate when before release.

We need add type for the git commit message, like `feat: provide a new feature`.

The type can be `feat`, `fix`, `docs`, `style`, `refactor`, `perf`, `test`, `chore`, `revert`.

See [Conventional Commits](https://www.conventionalcommits.org/en/v1.0.0/) for more information.

Also see it in [angular](https://github.com/angular/angular/blob/22b96b9/CONTRIBUTING.md#type).

## Publish packages to pub.dev for admins

Admins can use `melos version` to generate the version and publish it.

1. Run `melos version` to generate the version. Or use `melos version --yes` to skip the version prompt.
2. Publish, have two ways:
   1. Run `melos publish` to publish the packages.
   2. Create a new release in GitHub, the GitHub Action will publish the packages.
