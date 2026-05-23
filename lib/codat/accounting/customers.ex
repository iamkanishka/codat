defmodule Codat.Accounting.Customers do
  @moduledoc """
  Read and write accounting customers (debtors / clients).
  """

  use Codat.API,
    base_path: "/companies/:company_id/connections/:connection_id/push/customers",
    list_path: "/companies/:company_id/data/customers",
    data_type: "customers",
    supports: [
      :list,
      :get,
      :create,
      :update,
      :delete,
      :get_create_model,
      :get_update_model,
      :stream,
      :fetch_all
    ]
end
