# Enterprise PostgreSQL Backup & Disaster Recovery Strategy

## 1. Disaster Recovery Objectives (SLA Targets)

For an enterprise modern retail e-commerce platform handling financial transactions, the backup architecture is governed by strict Service Level Agreements (SLAs):

* **Recovery Point Objective (RPO) < 5 minutes**: Maximum allowable data loss window in the event of hardware or datacenter failure.
* **Recovery Time Objective (RTO) < 15 minutes**: Maximum allowable time to restore full service following a disaster declaration.

---

## 2. Multi-Tiered Backup Architecture

```mermaid
flowchart TD
    subgraph Primary["Primary PostgreSQL Instance (Master)"]
        DB[(Production Database)]
        WAL[WAL Write-Ahead Logs]
    end

    subgraph Archiving["Continuous Archiving Tier"]
        WAL -->|archive_command| S3_WAL["S3 / Cloud Storage (WAL Archive)"]
    end

    subgraph Scheduled["Automated Scheduled Backups"]
        DB -->|Daily pg_dump -Fc| S3_Daily["Daily Logical Dumps (.dump)"]
        DB -->|Weekly pg_basebackup| S3_Base["Weekly Physical Base Backups"]
    end

    subgraph Recovery["Disaster Recovery / Standby"]
        S3_Base -->|Restore Base| StandbyDB[(Recovered Instance)]
        S3_WAL -->|Replay WAL to Target Time| StandbyDB
    end
```

### Tier 1: Continuous WAL Archiving (Point-In-Time-Recovery)
PostgreSQL records all database modifications into Write-Ahead Log (WAL) segments (16MB files). By streaming these files continuously to durable cloud object storage (e.g., AWS S3 with cross-region replication), the database achieves an RPO under 1 minute.

#### `postgresql.conf` WAL Configuration
```ini
wal_level = replica
archive_mode = on
archive_command = 'test ! -f /mnt/wal_archive/%f && cp %p /mnt/wal_archive/%f'
archive_timeout = 300  # Forces segment switch every 5 minutes during low traffic
```

### Tier 2: Daily Compressed Logical Backups (`pg_dump`)
* **Format**: PostgreSQL Custom Format (`-F c`), compressed, with table blobs and parallel restore capability.
* **Retention**: 30 daily snapshots, 12 monthly snapshots.
* **Script**: Run automated via `scripts/backup.sh` or `scripts/backup.ps1`.

---

## 3. Step-by-Step Point-In-Time-Recovery (PITR) Procedure

If an accidental table drop, corrupted transaction, or ransomware incident occurs at `2026-11-04 14:32:00 UTC`, follow this recovery procedure to roll back state to `2026-11-04 14:31:59 UTC`:

### Step 1: Stop PostgreSQL Service
```bash
sudo systemctl stop postgresql
```

### Step 2: Backup the Current Data Directory
```bash
mv /var/lib/postgresql/data /var/lib/postgresql/data_damaged_copy
```

### Step 3: Restore the Latest Base Backup
```bash
tar -xvf /mnt/backups/base_backup_20261101.tar.gz -C /var/lib/postgresql/data
```

### Step 4: Configure Recovery Target Settings
Create the recovery signal and configure recovery parameters in `postgresql.conf` (or `postgresql.auto.conf`):

```bash
touch /var/lib/postgresql/data/recovery.signal
```

Add to `/var/lib/postgresql/data/postgresql.conf`:
```ini
restore_command = 'cp /mnt/wal_archive/%f %p'
recovery_target_time = '2026-11-04 14:31:59 UTC'
recovery_target_action = 'promote'
```

### Step 5: Start PostgreSQL and Monitor Replay
```bash
sudo systemctl start postgresql
tail -f /var/log/postgresql/postgresql.log
```
The engine will read the base backup, pull WAL segments from the archive, replay every committed transaction sequentially, halt at the exact target second, and promote the cluster to read-write mode.

---

## 4. Disaster Recovery Testing & Validation Drills

* **Monthly Automated Restore Drills**: A headless cron job pulls the latest daily backup into an isolated staging container, executes `tests/database_test_suite.sql`, and verifies checksums.
* **Backup Integrity Checks**: Run `pg_restore --list <backup_file>` to verify catalog consistency before archiving.
