Feature: Select the external network of each Nestor stack
  Scenario Outline: Make and Compose use the same physical network
    Given a stack with <configuration>
    When Make ensures the network and Compose renders the service
    Then both use the external network "<network>"
    And the service retains the DNS alias "ai-nestor"

    Examples:
      | configuration                                | network   |
      | no network settings                          | ai-nestor |
      | NESTOR_NETWORK_NAME=avalanche                | avalanche |
      | NESTOR_NETWORK=legacy                        | legacy    |
      | NESTOR_NETWORK_NAME=case and NESTOR_NETWORK=old | case   |
      | NESTOR_NETWORK_NAME=corleone in .env         | corleone  |
