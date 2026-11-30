# benny

benny gives you two hermes cron jobs for slack issue reports. one triages each report. the other reproduces confirmed bugs and may prepare a small draft fix.

the files in this directory are dormant setup and cron prompt sources. the plugin loader does not register them, so they do not appear in `skills_list`.

## set it up

1. point hermes at [`FOR_AGENTS.md`](./FOR_AGENTS.md) and name the target repository.
2. let setup merge this whole directory into the target at `.hermes/automations/benny/`. it must preserve destination-only files and review conflicts instead of overwriting local edits.
3. install and enable the pstack plugin for the hermes profile that runs the cron jobs. benny needs it for shared skills such as `pstack:why`, `pstack:tdd`, and `pstack:unslop`.
4. keep user-owned configuration outside the copied pack, for example in `.hermes/benny/`. adapt [`configuration.example.yaml`](./templates/configuration.example.yaml) and [`feature-map.example.md`](./skills/reproduce-and-fix-issues/references/feature-map.example.md).
5. commit `.hermes/automations/benny/` and any secret-free configuration before enabling either job.
6. review each cron job (`hermes cron create`, or the `cronjob` tool) before it is enabled. then send a harmless test report and verify every source-channel post stays in the original thread.

## install the nested skills as hermes skills

the loader does not register `skills/*/SKILL.md` here, and the cron prompts read them by path, which is enough. their frontmatter carries the hermes fields so each one can also be a normal skill. to install one, copy its directory into the profile skills directory, for example `cp -r skills/setup-benny ~/.hermes/skills/`. relative links such as `../../templates/` only resolve inside the pack, so keep using the pack path for the operational files.
