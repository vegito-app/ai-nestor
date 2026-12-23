Feature: SSH access to the Nestor rootless workspace
  Scenario: Disabled bridge
    Given NESTOR_SSH_BRIDGE is false
    When Nestor starts
    Then no bridge is cloned, started or published
  Scenario: Rootless runtime failure
    Given /proc cannot be mounted by the nested runtime
    When the bridge preflight starts
    Then the bridge reports the OCI error without modifying the outer daemon
  Scenario: Agent SSH access
    Given a pinned bridge checkout and an authorized agent public key
    And the nested Docker daemon is ready
    When the bridge starts
    Then the inner daemon socket and workspaces are available through SSH
    And Docker TCP 2375, KVM and unrelated credentials are not inherited
    And SSH host keys persist across recreation
  Scenario: Client connects from AI Assistant
    Given an explicit private network bind address on the outer host
    When AI Assistant connects with its dedicated private key
    Then key authentication succeeds and the daemon ID matches the inner daemon
