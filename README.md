# Bazel Cache Cleaner

A lightweight Bash utility to analyze local Bazel caches, visualize disk usage, and automatically clean up "Zombie Caches" (build artifacts from projects that have been deleted or moved).

## Why?

Bazel creates a unique cache directory for every workspace path. If you delete a project folder or rename it, Bazel **does not** automatically delete the corresponding 10GB+ cache. Over time, this leads to massive disk space waste ("Zombie Caches").

This script:
1.  **Scans** your `~/.cache/bazel` directory.
2.  **Identifies** which cache belongs to which project.
3.  **Detects** if the source project still exists.
4.  **Safely removes** caches for missing projects.

## Installation

```bash
# Clone the repo
git clone [https://github.com/MrAMS/bazel-cleaner.git](https://github.com/MrAMS/bazel-cleaner.git)
cd bazel-cleaner

# Make executable
chmod +x bazel-cleaner.sh
