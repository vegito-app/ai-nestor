

*** Settings ***
Library           Collections
Library           RequestsLibrary

Suite Setup       Create Session To Nestor

*** Variables ***
${BASE_URL}       %{VEGITO_AI_NESTOR_BASE_URL=http://nestor:11111}

*** Keywords ***
Create Session To Nestor
    Create Session    nestor    ${BASE_URL}

Create Test Task
    ${response}=    POST On Session
    ...    nestor
    ...    /agent/tasks
    ...    json={"goal":"Liste les fichiers de ./ puis termine.","max_iterations":5}
    Should Be Equal As Integers    ${response.status_code}    200

    ${body}=    Set Variable    ${response.json()}
    Dictionary Should Contain Key    ${body}    ID

    RETURN    ${body}[ID]

*** Test Cases ***
Health Endpoint Must Respond
    ${response}=    GET On Session    nestor    /
    Should Be True    ${response.status_code} < 500

Create Task Must Return Task Id
    ${task_id}=    Create Test Task
    Should Not Be Empty    ${task_id}

Task Endpoint Must Exist
    ${task_id}=    Create Test Task

    ${response}=    GET On Session
    ...    nestor
    ...    /agent/tasks/${task_id}

    Should Be Equal As Integers    ${response.status_code}    200

    ${body}=    Set Variable    ${response.json()}
    Should Be Equal    ${body}[ID]    ${task_id}

Task Logs Endpoint Must Exist
    ${task_id}=    Create Test Task

    ${response}=    GET On Session
    ...    nestor
    ...    /agent/tasks/${task_id}/logs

    Should Be Equal As Integers    ${response.status_code}    200

Task Events Endpoint Must Exist
    ${task_id}=    Create Test Task

    ${response}=    GET On Session
    ...    nestor
    ...    /agent/tasks/${task_id}/events

    Should Be Equal As Integers    ${response.status_code}    200