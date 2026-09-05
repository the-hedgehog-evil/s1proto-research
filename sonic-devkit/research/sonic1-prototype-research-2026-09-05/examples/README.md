# Examples

These examples demonstrate one contract at a time. They use original
definitions and small functions, not a level editor or manual hex edits.

Run them from the repository root:

```bash
python3 examples/01_provenance.py /path/to/sonic1prototype.bin
python3 examples/02_zone_records.py /path/to/sonic1prototype.bin
python3 examples/03_map256_fixture.py
python3 examples/04_object_record.py
python3 examples/05_gravity_slope.py
python3 examples/06_sound_loader.py /path/to/sonic1prototype.bin
```

The examples that read the ROM verify its size and hash before interpreting
prototype data. The synthetic examples do not require the ROM.
