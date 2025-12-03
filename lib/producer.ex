defmodule OffBroadwaySequin.Producer do
  @moduledoc """
  A GenStage Producer for Sequin.

  Broadway producer acts as a consumer for the specified Sequin consumer group.

  ## Producer Options

    * `:consumer_group` - Required. Sequin consumer group name.

    * `:base_url` - Optional. The base URL for the Sequin API.
      Defaults to "https://api.sequinstream.com/api".

    * `:token` - Required. The Sequin API authentication token.

    * `:receive_interval` - Optional. The interval in milliseconds to wait
      before retrying when no messages are available. Defaults to 5000ms (5 seconds).

  ## Acknowledgements

  Both successful and failed messages are acknowledged by default. Use
  `Broadway.Message.configure_ack/2` to change this behaviour for
  failed messages.
  """

  use GenStage

  alias Broadway.Message
  alias Broadway.Producer
  alias OffBroadwaySequin.Acknowledger
  alias OffBroadwaySequin.SequinClient

  require Logger

  @behaviour Producer

  # Maximum number of messages that can be requested from the Sequin API in a single call
  @max_api_demand 1000

  @impl GenStage
  def init(opts) do
    {:ok, sequin_config} = SequinClient.init(opts)
    receive_interval = Keyword.get(opts, :receive_interval, 5000)

    state = %{
      demand: 0,
      draining: false,
      receive_timer: nil,
      receive_interval: receive_interval,
      sequin_client: SequinClient,
      sequin_config: sequin_config
    }

    {:producer, state}
  end

  @impl GenStage
  def handle_demand(incoming_demand, state) do
    handle_receive_messages(%{state | demand: state.demand + incoming_demand})
  end

  @impl GenStage
  def handle_info(:receive_messages, state) do
    handle_receive_messages(%{state | receive_timer: nil})
  end

  @impl GenStage
  def handle_info(_, state) do
    {:noreply, [], state}
  end

  @impl Producer
  def prepare_for_draining(state) do
    {:noreply, [], %{state | draining: true}}
  end

  @impl GenStage
  def terminate(_reason, _state) do
    :ok
  end

  # Don't fetch messages when draining
  defp handle_receive_messages(%{draining: true} = state) do
    {:noreply, [], state}
  end

  # Only fetch when we have demand and no pending timer
  defp handle_receive_messages(%{receive_timer: nil, demand: demand} = state) when demand > 0 do
    messages = receive_messages_from_api(state, demand)
    new_demand = demand - length(messages)

    receive_timer =
      case {messages, new_demand} do
        # No messages received - schedule retry after interval
        {[], _} -> schedule_receive_messages(state.receive_interval)
        # Demand satisfied - no timer needed
        {_, 0} -> nil
        # Got messages but still have demand - fetch immediately
        _ -> schedule_receive_messages(0)
      end

    {:noreply, messages, %{state | demand: new_demand, receive_timer: receive_timer}}
  end

  defp handle_receive_messages(state) do
    {:noreply, [], state}
  end

  # Fetch messages from the API, chunking requests to respect the 1000 message limit
  defp receive_messages_from_api(state, total_demand) do
    %{sequin_client: client, sequin_config: config} = state

    # Chunk demand into chunks of max 1000 to respect API limits
    fetch_messages_chunked(client, config, total_demand, [])
  end

  # Recursively fetch messages in chunks until demand is satisfied or no messages returned
  defp fetch_messages_chunked(_client, _config, 0, acc), do: Enum.reverse(acc)

  defp fetch_messages_chunked(client, config, remaining_demand, acc) do
    # Request min of remaining demand and max API limit
    chunk_size = min(remaining_demand, @max_api_demand)

    case client.receive(chunk_size, config) do
      {:ok, messages} ->
        wrapped_messages = wrap_received_messages(messages, client, config)
        received_count = length(messages)

        # If we got no messages, stop fetching even if we have remaining demand
        if received_count == 0 do
          Enum.reverse(acc)
        else
          new_acc = Enum.reverse(wrapped_messages) ++ acc
          new_remaining = remaining_demand - received_count

          # If we got fewer messages than requested, the queue is likely empty
          # so stop fetching even if we have remaining demand
          if received_count < chunk_size do
            Enum.reverse(new_acc)
          else
            fetch_messages_chunked(client, config, new_remaining, new_acc)
          end
        end

      {:error, reason} ->
        Logger.error("Failed to fetch messages from Sequin. Reason: #{inspect(reason)}")
        # Return whatever we've fetched so far
        Enum.reverse(acc)
    end
  end

  defp wrap_received_messages(messages, client, config) do
    Enum.map(messages, fn message ->
      %Message{
        data: message,
        metadata: %{},
        acknowledger: {Acknowledger, {client, config}, %{id: message.ack_id}}
      }
    end)
  end

  defp schedule_receive_messages(interval) do
    Process.send_after(self(), :receive_messages, interval)
  end
end
