# About

How we run [`pi`](https://pi.dev) in a container.

# Setup steps

## Local machine

Debian and derivatives:

```sh
# passt: podman needs this for networking stuff
$ sudo apt install podman passt
```

## pi's config dir

At runtime, we mount

```
[host] ~/.pi-container/agent --> [container] /root/.pi/agent (HOME=/root)
```

`themes/`, `mcp.json`, `lsp.json` and `models.json` (custom providers, see
below) are backed by our dotfiles repo.

### `settings.json`

```json
{
  "lastChangelogVersion": "1.5.2",
  "defaultProvider": "github-copilot",
  "defaultModel": "claude-haiku-5.5",
  "showHardwareCursor": true,
  "packages": [
    "git:github.com/DietrichGebert/ponytail",
    "npm:pi-web-access"
  ],
  "extensionChangelogVersions": {
    "{\"source\":\"npm:pi-web-access\",\"scope\":\"user\"}": "0.47.0",
    "{\"source\":\"npm:pi-subagents\",\"scope\":\"user\"}": "0.88.1",
    "{\"source\":\"npm:pi-open-tui\",\"scope\":\"user\"}": "0.4.5"
  },
  "theme": "opencode",
  "terminal": {
    "trueColor": true
  },
  "deviceId": "<some UUID>"
}
```

This mixes info we can have in dotfiles (`theme`, `terminal`, maybe
`packages`) with host-specific things (`*ChangelogVersion*`, `deviceId`), so
for now manage this file by hand on each host.


## Build and run

Build: `build.sh`

Run (example):

```sh
# GH_TOKEN: `gh` needs a logged in user to work. We use a fine-grained PAT with
# read-only perms.
pi-container(){
    local pi_agent_home=$HOME/.pi-container/agent
    mkdir -p $pi_agent_home
    podman run --rm -it \
        -v $PWD:$PWD \
        -v $pi_agent_home:/root/.pi/agent \
        -e SOME_API_KEY \
        -e GH_TOKEN \
        -w $PWD \
        $@ \
        pi-container:latest
}

$ pi-container --other-podman-options-here
root@<random_hostname>:/path/to/workdir# pi
```

Mounting `-v $PWD:$PWD` and setting `-w/--workdir $PWD` makes this behave like
`opencode`. Also in the session list (`/resume`) you'll have the correct
project dir listed, whereas `-v $PWD:/workspace` will have each session be run
in the container's `/workspace` which will also be the session's project dir.

## Theme

We gave `pi` `~/.config/alacritty/alacritty.toml` (our terminal's config, esp.
colors) and asked it to create a theme "opencode" which looks like `opencode`
v1.19.5's "system" theme. This is now in `~/.pi/agent/themes/opencode.json`
(dotfiles).

Use `/settings` -> Theme, select "opencode".


## Extensions

In the container, run `pi-install-extensions.sh` (from `Dockerfile`). Once they
are installed (on the host), use `pi update --extensions` in the container to
update.


## Provider setup

GitHub and OpenAI don't seem to work with just an API key, or at least we
didn't manage to set things up such that they do. Run the steps below once per
host.

### GitHub Copilot

They don't seem to support API keys (at least not w/ our plan). Use `/login` ->
"Sign in with an account". Stuff gets written to `~/.pi/agent/auth.json`

```json
{
  "github-copilot": {
    "type": "oauth",
    "refresh": "ghu_XXXXXXXXXXXXXXYYYYYYYYYY",
    "access": .....
    "expires": YYYYYYYYYYYYYYY,
    "availableModelIds": [
      "claude-haiku-5.5",
      ...
    ]
  }
}
```

### OpenAI

`/login` -> Sign in with an account -> OpenAI Codex (*not* plain "OpenAI") ->
Device code login (headless), go to the URL (login there if not already done),
paste code.

The option "Browser login" only works if we forward a port (1455 or smth,
`podman run --publish <port>`) since `pi` will open a local web page at
`localhost:<port>` during the login process (untested).


### Custom providers

Go into `models.json`. We used `pi` to convert our config from `opencode`.
