defmodule Codat.Accounting.Accounts do
  @moduledoc """
  Read and write the chart of accounts (GL accounts).

  Accounts are the building blocks of accounting — every transaction maps to one or more
  accounts. Use `list/2,3` to fetch the chart of accounts for a company.

  ## Account Types

  | Type          | Subtypes                                                   |
  |---------------|------------------------------------------------------------|
  | `Asset`       | Current, NonCurrent, Fixed                                 |
  | `Liability`   | Current, NonCurrent                                        |
  | `Equity`      | `CommonStock`, `RetainedEarnings`, `OpeningBalanceEquity`  |
  | `Income`      | Operating, NonOperating                                    |
  | `Expense`     | Operating, NonOperating, Depreciation, CostOfSales         |

  """

  use Codat.API,
    base_path: "/companies/:company_id/connections/:connection_id/push/accounts",
    list_path: "/companies/:company_id/data/accounts",
    data_type: "accounts",
    list: true,
    get: true,
    create: true,
    get_create_model: true,
    stream: true,
    fetch_all: true
end
