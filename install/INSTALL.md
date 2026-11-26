# Install: tape_lite-1.0.0

## Contents

- `dqrkuss_tape_lite` 1.0.0

## Requirements

- OneSync.
- Nothing else: the script is standalone. Its README lists what it uses when it is there (framework, oxmysql).

## server.cfg

Put the `dqrkuss_tape_lite` folder (and the free assets above) into `resources/`, then ensure in this order (after your framework and oxmysql, if you use them):

```cfg
ensure dqrkuss_tape_lite
```

## Database

None: no database tables.

## Permissions

The README lists every command and the ace or framework group it needs.

## Configuration

Every product keeps its settings in its own `config/` folder (`config/main.lua` = the everyday settings) and its texts in `locales/`.
