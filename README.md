# Linux Backup Manager

A Bash-based backup utility that creates timestamped compressed archives, verifies archive integrity, records execution activity, and enforces an automated retention policy.

## Problem Statement

Manual backup processes can be inconsistent and difficult to maintain. Archives may be created without integrity checks, execution results may not be recorded, and outdated backups can accumulate until they consume available storage.

## Solution

Linux Backup Manager automates the backup workflow through a Bash script that:

- Validates the source directory before starting.
- Creates a timestamped `.tar.gz` archive.
- Verifies the generated archive before treating the backup as successful.
- Records backup operations and errors in a log file.
- Retains the seven newest matching backup archives and removes older ones after successful verification.

## Architecture

![Linux Backup Manager Architecture](docs/diagrams/architecture.png)

The workflow covers source validation, archive creation, integrity verification, activity logging, and retention cleanup.

The editable architecture diagram is available in [linux-backup-manager.drawio](docs/diagrams/linux-backup-manager.drawio).

## Screenshots

| Successful Backup | Backup Retention |
|:---:|:---:|
| ![Successful Backup](docs/screenshots/successful-backup.png) | ![Backup Retention](docs/screenshots/retention-policy.png) |
| Automated Tests | |
| ![Automated Tests](docs/screenshots/automated-tests.png) | |

## Features

- Timestamped `.tar.gz` backup archives
- Source directory validation
- Archive integrity verification
- Timestamped activity and error logging
- Automatic retention of the seven newest matching backups
- Automated test suite
- Compatibility with macOS Bash 3.2 and common Linux Bash environments

## Technology Stack

- **Language:** Bash
- **Archiving:** `tar`
- **Utilities:** Standard Unix command-line tools
- **Automation:** GitHub Actions
- **Testing:** Bash test script
- **Version Control:** Git and GitHub

## Requirements

- Bash
- `tar`
- Standard Unix utilities

## Installation and Usage

Make the backup script executable:

```bash
chmod +x backup.sh
```

Run a backup by providing the source directory and backup destination:

```bash
./backup.sh /path/to/source /path/to/backups
```

### Example

Create a sample source directory and file:

```bash
mkdir -p ~/backup-demo/source
echo "Hello backup" > ~/backup-demo/source/example.txt
```

Run the backup:

```bash
./backup.sh ~/backup-demo/source ~/backup-demo/backups
```

The script creates a timestamped compressed archive in the specified destination.

## Backup Workflow

1. **Input validation:** Checks that the source directory is valid before proceeding.
2. **Archive creation:** Packages the source directory into a timestamped `.tar.gz` archive.
3. **Integrity verification:** Checks the generated archive before considering the backup successful.
4. **Logging:** Records execution timestamps, backup results, errors, and retention activity.
5. **Retention cleanup:** After successful verification, keeps the seven newest matching archives and removes older matching files.

## Logging

The script creates `backup.log` in the backup destination.

The log records:

- Execution timestamps
- Backup creation results
- Errors encountered during execution
- Retention cleanup activity

This provides an operational record that can be reviewed when troubleshooting backup runs.

## Retention Policy

The retention policy keeps the seven newest matching backup archives in the selected destination.

Older matching archives are removed only after a new archive has been created and verified successfully.

**Important operational considerations:**

- Use a dedicated backup directory.
- Review the destination contents before the first run.
- Retention cleanup targets matching `backup_*_<source>.tar.gz` archives.
- Test the script with disposable data before using it with important files.

This utility is designed for backup automation demonstrations and does not replace a tested disaster-recovery process, off-site storage, or a comprehensive backup strategy.

## Automated Tests

Run the test suite:

```bash
chmod +x tests/test-backup.sh
./tests/test-backup.sh
```

The test suite checks:

- Backup archive creation
- Archive contents
- Handling of a missing source directory
- Seven-backup retention behavior

## Continuous Integration

GitHub Actions provides automated validation on pushes and pull requests using an Ubuntu Linux runner.

The CI workflow:

- Validates Bash syntax for the backup script and test script.
- Runs automated tests covering archive creation, archive contents, invalid source handling, and retention behavior.
- Reports workflow results through GitHub Actions.

Workflow configuration: `.github/workflows/ci.yml`

## Project Structure

```text
linux-backup-manager/
├── backup.sh
├── tests/
│   └── test-backup.sh
├── docs/
│   ├── diagrams/
│   │   ├── architecture.png
│   │   └── linux-backup-manager.drawio
│   └── screenshots/
│       ├── successful-backup.png
│       ├── retention-policy.png
│       └── automated-tests.png
├── .github/
│   └── workflows/
│       └── ci.yml
└── README.md
```

## Engineering Areas

- Bash scripting and shell compatibility
- File archiving and compression with `tar`
- Input validation and error handling
- Archive integrity verification
- Logging and retention automation
- Automated testing
- GitHub Actions CI
- Git-based version control

## Future Enhancements

- Dry-run mode for previewing backup operations
- Configurable retention count
- File and directory exclusion patterns
- Restore functionality
- Optional remote backup destinations

## Author

**Umar Arshad** · [GitHub](https://github.com/umararshad0)
