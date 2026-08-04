# OffBroadwaySequin

A [Broadway](https://hexdocs.pm/broadway/introduction.html) producer implementation for [Sequin](https://sequin.io) consumer groups.

Flickswitch fork of [sequinstream/off_broadway_sequin](https://github.com/sequinstream/off_broadway_sequin),
which has had no commits since November 2024. On top of upstream 0.1.3 this adds
retry scheduling when the stream is empty (upstream stalls), `prepare_for_draining/1`,
and demand chunking for the Sequin API's 1000-message limit. See CHANGELOG.md.

## Installation

Published to the private `flickswitch` hex repository, not to hex.pm. Register the
repository once per machine — reads need a token, ask SRE for it:

```sh
curl -sS https://hex.flickswitch.cloud/repos/flickswitch/public_key -o /tmp/flickswitch_hex_public_key.pem
mix hex.repo add flickswitch https://hex.flickswitch.cloud/repos/flickswitch \
  --public-key /tmp/flickswitch_hex_public_key.pem --auth-key <read-token>
```

Then add the dependency:

```elixir
def deps do
  [
    {:off_broadway_sequin, "~> 0.2.0", repo: "flickswitch"}
  ]
end
```

## Usage

Configure Broadway to use the Sequin producer:

```elixir
defmodule MyApp.Pipeline do
  use Broadway

  def start_link(_opts) do
    Broadway.start_link(__MODULE__,
      name: __MODULE__,
      producer: [
        module: {
          OffBroadwaySequin.Producer,
          consumer: "my-consumer-group",
          token: "your-sequin-token"
        }
      ],
      processors: [
        default: [concurrency: 10]
      ]
    )
  end

  def handle_message(_, message, _) do
    message
  end
end
```

### Producer Options

- `:consumer` - Required. The name of your Sequin consumer group.

- `:token` - Required. Your Sequin API authentication token.

- `:base_url` - Optional. The base URL for the Sequin API.
  Defaults to "https://api.sequinstream.com/api".

- `:receive_interval` - Optional. How long to wait, in milliseconds, before
  retrying after the API returns no messages. Defaults to 5000.

## Example

See our [example project](https://github.com/sequinstream/sequin/tree/main/examples/elixir_broadway) for an end-to-end example of how to use this library.

## Learn More

- [Broadway Documentation](https://hexdocs.pm/broadway/introduction.html)
- [Sequin Documentation](https://docs.sequin.io)
- [Off Broadway Producers](https://hexdocs.pm/broadway/introduction.html#non-official-off-broadway-producers)

## License

MIT
