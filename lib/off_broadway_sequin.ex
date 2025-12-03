defmodule OffBroadwaySequin do
  @moduledoc """
  A Broadway producer for Sequin streams.

  Sequin is a tool for streaming data from databases using CDC (Change Data Capture).
  This library provides a Broadway producer that makes it easy to consume Sequin streams
  in your Elixir applications.

  ## Installation

  Add `off_broadway_sequin` to your list of dependencies in `mix.exs`:

      def deps do
        [
          {:off_broadway_sequin, "~> 0.1.0"}
        ]
      end

  ## Usage

  To use the Sequin producer in your Broadway pipeline:

      Broadway.start_link(MyBroadway,
        name: MyBroadway,
        producer: [
          module: {OffBroadwaySequin.Producer,
            consumer_group: "my_consumer_group",
            token: "your_api_token",
            base_url: "https://api.sequinstream.com",
            receive_interval: 5000
          }
        ],
        processors: [
          default: [concurrency: 10]
        ]
      )

  See `OffBroadwaySequin.Producer` for more details on configuration options.
  """

  @doc """
  Returns the version of the library.
  """
  def version, do: Application.spec(:off_broadway_sequin, :vsn) |> to_string()
end
