
; Emergency Ambulance Dispatch and Patient Priority System
; Maximum 5 patients and 2 ambulances
; Patient status: 0=Empty, 1=Waiting, 2=Dispatched, 3=Completed
; Ambulance status: 0=Available, 1=Busy, 2=Out of Service

.MODEL SMALL
.STACK 100H

MAX_PATIENTS   EQU 5
MAX_AMBULANCES EQU 2
MAX_HISTORY    EQU 1

.DATA

titleMsg DB 13,10,'====================================================',13,10
         DB ' EMERGENCY AMBULANCE DISPATCH AND PRIORITY SYSTEM',13,10
         DB '====================================================','$'

menuMsg DB 13,10,13,10,'MAIN MENU',13,10
        DB '1. Register patient',13,10
        DB '2. View patient records',13,10
        DB '3. Manage ambulance availability',13,10
        DB '4. Dispatch highest-priority patient',13,10
        DB '5. Complete ambulance trip',13,10
        DB '6. Undo latest active dispatch',13,10
        DB '7. View system summary',13,10
        DB '0. Exit',13,10
        DB 'Enter choice: $'

invalidChoiceMsg DB 13,10,'Invalid menu choice.','$'
invalidInputMsg  DB 13,10,'Invalid input. Enter a value in the stated range.','$'
pressKeyMsg      DB 13,10,'Press any key to continue...','$'
goodbyeMsg       DB 13,10,'Program terminated.','$'

registerHeadMsg DB 13,10,'--- PATIENT REGISTRATION ---','$'
fullMsg         DB 13,10,'Patient storage is full (maximum 5).','$'
idPrompt        DB 13,10,'Enter patient ID (1-65535): $'
agePrompt       DB 13,10,'Enter age (1-120): $'
emergencyPrompt DB 13,10,'Emergency level (1=Normal, 2=Urgent, 3=Critical): $'
distancePrompt  DB 13,10,'Distance in km (1-100): $'
duplicateMsg    DB 13,10,'Duplicate ID. This patient is already registered.','$'
registeredMsg   DB 13,10,'Patient registered. Priority score: $'

patientHeadMsg  DB 13,10,'--- PATIENT RECORDS ---','$'
noPatientMsg    DB 13,10,'No patients are registered.','$'
patientLabel    DB 13,10,'Patient ID: $'
ageLabel        DB ' | Age: $'
emergencyLabel  DB ' | Emergency: $'
distanceLabel   DB ' | Distance: $'
kmPriorityLabel DB ' km | Priority: $'
statusLabel     DB ' | Status: $'
ambulanceLabel  DB ' | Ambulance: $'
noneMsg         DB 'None','$'
normalMsg       DB 'Normal','$'
urgentMsg       DB 'Urgent','$'
criticalMsg     DB 'Critical','$'
emptyMsg        DB 'Empty','$'
waitingMsg      DB 'Waiting','$'
dispatchedMsg   DB 'Dispatched','$'
completedMsg    DB 'Completed','$'

ambulanceHeadMsg DB 13,10,'--- AMBULANCE AVAILABILITY ---','$'
ambulanceWord    DB 13,10,'Ambulance $'
colonSpaceMsg    DB ': $'
availableMsg     DB 'Available','$'
busyMsg          DB 'Busy','$'
outServiceMsg    DB 'Out of Service','$'
ambPrompt        DB 13,10,'Select ambulance number (1-2): $'
ambStatusPrompt  DB 13,10,'New status (0=Available, 2=Out of Service): $'
busyChangeMsg    DB 13,10,'Busy ambulance cannot be changed manually. Complete its trip first.','$'
ambUpdatedMsg    DB 13,10,'Ambulance status updated.','$'

dispatchHeadMsg DB 13,10,'--- PRIORITY-BASED DISPATCH ---','$'
noAmbMsg        DB 13,10,'No Available ambulance. Patients remain Waiting.','$'
noWaitingMsg    DB 13,10,'No patient is currently Waiting.','$'
dispatchMsg     DB 13,10,'Dispatched Patient ID $'
usingAmbMsg     DB ' using Ambulance $'
priorityLabel   DB ' | Priority score: $'
;msgg
completeHeadMsg DB 13,10,'--- TRIP COMPLETION ---','$'
completeAmbMsg  DB 13,10,'Enter Busy ambulance number (1-2): $'
notBusyMsg      DB 13,10,'That ambulance is not Busy.','$'
tripDoneMsg     DB 13,10,'Trip completed. Ambulance changed to Available.','$'
autoDispatchMsg DB 13,10,'Automatic redispatch to the next waiting patient:','$'

undoHeadMsg        DB 13,10,'--- UNDO LATEST DISPATCH ---','$'
noHistoryMsg       DB 13,10,'No dispatch history is available.','$'
inactiveHistoryMsg DB 13,10,'Latest dispatch is no longer active and cannot be undone.','$'
undoTargetMsg      DB 13,10,'Undoing dispatch of Patient ID $'
fromAmbMsg         DB ' from Ambulance $'
undoDoneMsg        DB 13,10,'Patient restored to Waiting; assignment cleared; ambulance restored to Available.','$'

summaryHeadMsg    DB 13,10,'--- SYSTEM SUMMARY ---','$'
totalLabel        DB 13,10,'Total registered patients: $'
waitingCountMsg   DB 13,10,'Waiting patients: $'
dispatchCountMsg  DB 13,10,'Currently dispatched patients: $'
completedCountMsg DB 13,10,'Completed trips: $'
availCountMsg     DB 13,10,'Available ambulances: $'
busyCountMsg      DB 13,10,'Busy ambulances: $'
outCountMsg       DB 13,10,'Out-of-Service ambulances: $'
historyCountMsg   DB 13,10,'Records in undo stack: $'

; arrays for storing patient information
patientIDs        DW MAX_PATIENTS DUP(0)
patientAges       DB MAX_PATIENTS DUP(0)
emergencyLevels   DB MAX_PATIENTS DUP(0)
patientDistances  DW MAX_PATIENTS DUP(0)
priorityScores    DW MAX_PATIENTS DUP(0)
patientStatuses   DB MAX_PATIENTS DUP(0)
assignedAmbulance DB MAX_PATIENTS DUP(0FFH)
arrivalOrders     DB MAX_PATIENTS DUP(0)
patientCount      DB 0

; stores the current status of both ambulances
ambulanceStatuses DB MAX_AMBULANCES DUP(0)

; keeps the information needed for the latest undo
historyPatient        DB MAX_HISTORY DUP(0)
historyAmbulance      DB MAX_HISTORY DUP(0)
historyPrevPatient    DB MAX_HISTORY DUP(0)
historyPrevAmbulance  DB MAX_HISTORY DUP(0)
historyPrevAssignment DB MAX_HISTORY DUP(0FFH)
historyTop            DB 0

; temporary values used while the program is running
tempID          DW 0
tempAge         DB 0
tempEmergency   DB 0
tempDistance    DW 0
selectedPatient DB 0FFH
selectedAmb     DB 0FFH
waitingTotal    DB 0
dispatchedTotal DB 0
completedTotal  DB 0
availableTotal  DB 0
busyTotal       DB 0
outTotal        DB 0

; prints a message on the screen
PRINT MACRO message
    LEA DX, message
    MOV AH, 09H
    INT 21H
ENDM

.CODE

; main menu and program control starts here
MAIN PROC
    MOV AX, @DATA
    MOV DS, AX
    PRINT titleMsg

MAIN_MENU:
    PRINT menuMsg
    CALL READ_NUMBER
    CMP AX, 0
    JNE CHECK_MENU_1
    JMP PROGRAM_EXIT
CHECK_MENU_1:
    CMP AX, 1
    JNE CHECK_MENU_2
    JMP DO_REGISTER
CHECK_MENU_2:
    CMP AX, 2
    JNE CHECK_MENU_3
    JMP DO_VIEW
CHECK_MENU_3:
    CMP AX, 3
    JNE CHECK_MENU_4
    JMP DO_AMBULANCE
CHECK_MENU_4:
    CMP AX, 4
    JNE CHECK_MENU_5
    JMP DO_DISPATCH
CHECK_MENU_5:
    CMP AX, 5
    JNE CHECK_MENU_6
    JMP DO_COMPLETE
CHECK_MENU_6:
    CMP AX, 6
    JNE CHECK_MENU_7
    JMP DO_UNDO
CHECK_MENU_7:
    CMP AX, 7
    JNE BAD_MENU_CHOICE
    JMP DO_SUMMARY
BAD_MENU_CHOICE:
    PRINT invalidChoiceMsg
    CALL PAUSE_SCREEN
    JMP MAIN_MENU

DO_REGISTER:
    CALL REGISTER_PATIENT
    CALL PAUSE_SCREEN
    JMP MAIN_MENU
DO_VIEW:
    CALL DISPLAY_PATIENTS
    CALL PAUSE_SCREEN
    JMP MAIN_MENU
DO_AMBULANCE:
    CALL MANAGE_AMBULANCE
    CALL PAUSE_SCREEN
    JMP MAIN_MENU
DO_DISPATCH:
    CALL DISPATCH_PATIENT
    CALL PAUSE_SCREEN
    JMP MAIN_MENU
DO_COMPLETE:       
    CALL COMPLETE_TRIP
    CALL PAUSE_SCREEN
    JMP MAIN_MENU
DO_UNDO:
    CALL UNDO_DISPATCH
    CALL PAUSE_SCREEN
    JMP MAIN_MENU
DO_SUMMARY:
    CALL DISPLAY_SUMMARY
    CALL PAUSE_SCREEN
    JMP MAIN_MENU

PROGRAM_EXIT:
    PRINT goodbyeMsg
    MOV AH, 4CH
    INT 21H
MAIN ENDP

; reads a multi-digit number from the keyboard
READ_NUMBER PROC
    PUSH BX
    PUSH CX
    PUSH DX
    MOV BX, 0
READ_DIGIT_LOOP:
    MOV AH, 01H
    INT 21H
    CMP AL, 13
    JE READ_NUMBER_DONE
    CMP AL, '0'
    JB READ_DIGIT_LOOP
    CMP AL, '9'
    JA READ_DIGIT_LOOP
    SUB AL, '0'
    MOV AH, 0
    PUSH AX
    MOV AX, BX
    MOV CX, 10
    MUL CX
    MOV BX, AX
    POP AX
    ADD BX, AX
    JMP READ_DIGIT_LOOP
READ_NUMBER_DONE:
    MOV AX, BX
    POP DX
    POP CX
    POP BX
    RET
READ_NUMBER ENDP

; prints a number by storing its digits in the stack
PRINT_NUMBER PROC
    PUSH AX
    PUSH BX
    PUSH CX
    PUSH DX
    CMP AX, 0
    JNE CONVERT_NUMBER
    MOV DL, '0'
    MOV AH, 02H
    INT 21H
    JMP PRINT_NUMBER_DONE
CONVERT_NUMBER:
    MOV CX, 0
    MOV BX, 10
DIVIDE_NUMBER:
    MOV DX, 0
    DIV BX
    PUSH DX
    INC CX
    CMP AX, 0
    JNE DIVIDE_NUMBER
DISPLAY_DIGIT:
    POP DX
    ADD DL, '0'
    MOV AH, 02H
    INT 21H
    LOOP DISPLAY_DIGIT
PRINT_NUMBER_DONE:
    POP DX
    POP CX
    POP BX
    POP AX
    RET
PRINT_NUMBER ENDP

; waits for a key before returning to the menu
PAUSE_SCREEN PROC
    PUSH AX
    PUSH DX
    PRINT pressKeyMsg
    MOV AH, 08H
    INT 21H
    POP DX
    POP AX
    RET
PAUSE_SCREEN ENDP

; FEATURE 1 - register new patient
REGISTER_PATIENT PROC
    PUSH AX
    PUSH BX
    PUSH SI
    PRINT registerHeadMsg
    ; check if arrays are full
    MOV AL, patientCount
    CMP AL, MAX_PATIENTS
    JB ASK_PATIENT_ID
    PRINT fullMsg
    JMP REGISTER_EXIT

ASK_PATIENT_ID:
    ; patient ID and check for duplicate
    PRINT idPrompt
    CALL READ_NUMBER
    CMP AX, 1
    JB BAD_PATIENT_ID
    MOV tempID, AX
    CALL FIND_PATIENT_BY_ID
    JNC DUPLICATE_PATIENT
    JMP ASK_PATIENT_AGE
BAD_PATIENT_ID:
    PRINT invalidInputMsg
    JMP ASK_PATIENT_ID
DUPLICATE_PATIENT:
    PRINT duplicateMsg
    JMP ASK_PATIENT_ID

ASK_PATIENT_AGE:
    ; validate the patient's age
    PRINT agePrompt
    CALL READ_NUMBER
    CMP AX, 1
    JB BAD_PATIENT_AGE
    CMP AX, 120
    JA BAD_PATIENT_AGE
    MOV tempAge, AL
    JMP ASK_EMERGENCY_LEVEL
BAD_PATIENT_AGE:
    PRINT invalidInputMsg
    JMP ASK_PATIENT_AGE

ASK_EMERGENCY_LEVEL:
    ; emergency level from 1 to 3
    PRINT emergencyPrompt
    CALL READ_NUMBER
    CMP AX, 1
    JB BAD_EMERGENCY_LEVEL
    CMP AX, 3
    JA BAD_EMERGENCY_LEVEL
    MOV tempEmergency, AL
    JMP ASK_DISTANCE
BAD_EMERGENCY_LEVEL:
    PRINT invalidInputMsg
    JMP ASK_EMERGENCY_LEVEL

ASK_DISTANCE:
    ;  distance
    PRINT distancePrompt
    CALL READ_NUMBER
    CMP AX, 1
    JB BAD_DISTANCE
    CMP AX, 100
    JA BAD_DISTANCE
    MOV tempDistance, AX
    JMP STORE_PATIENT
BAD_DISTANCE:
    PRINT invalidInputMsg
    JMP ASK_DISTANCE

STORE_PATIENT:
    ; store new patient in parallel array
    MOV AX, 0
    MOV AL, patientCount
    MOV SI, AX
    MOV BX, SI
    ADD BX, BX
    MOV AX, tempID
    MOV patientIDs[BX], AX
    MOV AX, tempDistance
    MOV patientDistances[BX], AX
    MOV AL, tempAge
    MOV patientAges[SI], AL
    MOV AL, tempEmergency
    MOV emergencyLevels[SI], AL
    ; every new patient starts with Waiting status
    MOV patientStatuses[SI], 1
    MOV assignedAmbulance[SI], 0FFH
    MOV AL, patientCount
    INC AL
    MOV arrivalOrders[SI], AL

    ; calculate score after storing the patient
    CALL CALCULATE_PRIORITY
    INC patientCount
    PRINT registeredMsg
    MOV BX, SI
    ADD BX, BX
    MOV AX, priorityScores[BX]
    CALL PRINT_NUMBER
REGISTER_EXIT:
    POP SI
    POP BX
    POP AX
    RET
REGISTER_PATIENT ENDP

; search ID array to detect duplicate patient
FIND_PATIENT_BY_ID PROC
    PUSH AX
    PUSH BX
    PUSH CX
    MOV SI, 0
    MOV CX, 0
    MOV CL, patientCount
    ; leave if no patient has registered
    CMP CX, 0
    JE PATIENT_NOT_FOUND
FIND_ID_LOOP:
    MOV BX, SI
    ADD BX, BX
    CMP AX, patientIDs[BX]
    JE PATIENT_FOUND
    INC SI
    LOOP FIND_ID_LOOP
PATIENT_NOT_FOUND:
    STC
    JMP FIND_ID_EXIT
PATIENT_FOUND:
    CLC
FIND_ID_EXIT:
    POP CX
    POP BX
    POP AX
    RET
FIND_PATIENT_BY_ID ENDP

; FEATURE 2 - calculate the patient's priority score
CALCULATE_PRIORITY PROC
    PUSH AX
    PUSH BX
    PUSH DX

    ; emergency level 10, 20 or 30
    MOV AX, 0
    MOV AL, emergencyLevels[SI]
    MOV BL, 10
    MUL BL
    MOV DX, AX

    ; child and elderly patients 5
    MOV AL, patientAges[SI]
    CMP AL, 12
    JB ADD_AGE_BONUS
    CMP AL, 60
    JAE ADD_AGE_BONUS
    JMP CHECK_DISTANCE_BONUS
ADD_AGE_BONUS:
    ADD DX, 5

CHECK_DISTANCE_BONUS:
    ; distance gives 0, 2, 4 extr
    MOV BX, SI
    ADD BX, BX
    MOV AX, patientDistances[BX]
    CMP AX, 5
    JB STORE_PRIORITY
    CMP AX, 10
    JA ADD_LONG_DISTANCE
    ADD DX, 2
    JMP STORE_PRIORITY
ADD_LONG_DISTANCE:
    ADD DX, 4 
    
STORE_PRIORITY:
    ; save final score in priority array
    MOV priorityScores[BX], DX
    POP DX
    POP BX
    POP AX
    RET
CALCULATE_PRIORITY ENDP

; displays all patient records
DISPLAY_PATIENTS PROC
    PUSH AX
    PUSH BX
    PUSH CX
    PUSH SI
    PRINT patientHeadMsg
    MOV CX, 0
    MOV CL, patientCount
    CMP CX, 0
    JNE DISPLAY_PATIENTS_START
    JMP DISPLAY_NO_PATIENT
DISPLAY_PATIENTS_START:
    MOV SI, 0
DISPLAY_PATIENT_LOOP:
    ; show one p in each loop
    MOV BX, SI
    ADD BX, BX
    PRINT patientLabel
    MOV AX, patientIDs[BX]
    CALL PRINT_NUMBER
    PRINT ageLabel
    MOV AX, 0
    MOV AL, patientAges[SI]
    CALL PRINT_NUMBER
    PRINT emergencyLabel
    MOV AL, emergencyLevels[SI]
    CALL PRINT_EMERGENCY
    PRINT distanceLabel
    MOV BX, SI
    ADD BX, BX
    MOV AX, patientDistances[BX]
    CALL PRINT_NUMBER
    PRINT kmPriorityLabel
    MOV AX, priorityScores[BX]
    CALL PRINT_NUMBER
    PRINT statusLabel
    MOV AL, patientStatuses[SI]
    CALL PRINT_PATIENT_STATUS
    PRINT ambulanceLabel
    MOV AL, assignedAmbulance[SI]
    CMP AL, 0FFH
    JE PRINT_NO_AMBULANCE
    MOV AH, 0
    INC AX
    CALL PRINT_NUMBER
    JMP PATIENT_LINE_DONE
PRINT_NO_AMBULANCE:
    PRINT noneMsg
PATIENT_LINE_DONE:
    INC SI
    DEC CX
    JZ DISPLAY_PATIENT_EXIT
    JMP DISPLAY_PATIENT_LOOP
    JMP DISPLAY_PATIENT_EXIT
DISPLAY_NO_PATIENT:
    PRINT noPatientMsg
DISPLAY_PATIENT_EXIT:
    POP SI
    POP CX
    POP BX
    POP AX
    RET
DISPLAY_PATIENTS ENDP

; print the emergency-level
PRINT_EMERGENCY PROC
    CMP AL, 1
    JE PRINT_NORMAL
    CMP AL, 2
    JE PRINT_URGENT
    PRINT criticalMsg
    RET
PRINT_NORMAL:
    PRINT normalMsg
    RET
PRINT_URGENT:
    PRINT urgentMsg
    RET
PRINT_EMERGENCY ENDP

; print Waiting, Dispatched or Completed
PRINT_PATIENT_STATUS PROC
    CMP AL, 1
    JE STATUS_WAITING
    CMP AL, 2
    JE STATUS_DISPATCHED
    CMP AL, 3
    JE STATUS_COMPLETED
    PRINT emptyMsg
    RET
STATUS_WAITING:
    PRINT waitingMsg
    RET
STATUS_DISPATCHED:
    PRINT dispatchedMsg
    RET
STATUS_COMPLETED:
    PRINT completedMsg
    RET
PRINT_PATIENT_STATUS ENDP

; FEATURE 3 - manage ambulance availability
MANAGE_AMBULANCE PROC
    PUSH AX
    PUSH SI
    PRINT ambulanceHeadMsg
    CALL DISPLAY_AMBULANCES
SELECT_AMBULANCE:
    ; ask which ambulance will be changed
    PRINT ambPrompt
    CALL READ_NUMBER
    CMP AX, 1
    JB BAD_AMBULANCE_SELECTION
    CMP AX, MAX_AMBULANCES
    JA BAD_AMBULANCE_SELECTION
    DEC AX
    MOV SI, AX
    ; a Busy ambulance cannot be changed manually
    CMP ambulanceStatuses[SI], 1
    JE CANNOT_CHANGE_BUSY
SELECT_NEW_STATUS:
    ; take the new ambulance status
    PRINT ambStatusPrompt
    CALL READ_NUMBER
    CMP AX, 0
    JE SET_AMBULANCE_STATUS
    CMP AX, 2
    JE SET_AMBULANCE_STATUS
    PRINT invalidInputMsg
    JMP SELECT_NEW_STATUS
SET_AMBULANCE_STATUS:
    ; save the new status
    MOV ambulanceStatuses[SI], AL
    PRINT ambUpdatedMsg
    CMP ambulanceStatuses[SI], 0
    JNE MANAGE_AMBULANCE_EXIT
    MOV AX, SI
    ; try to serve a Waiting patient if it becomes Available
    CALL AUTO_DISPATCH_FOR_AMB
    JMP MANAGE_AMBULANCE_EXIT
BAD_AMBULANCE_SELECTION:
    PRINT invalidInputMsg
    JMP SELECT_AMBULANCE
CANNOT_CHANGE_BUSY:
    PRINT busyChangeMsg
MANAGE_AMBULANCE_EXIT:
    POP SI
    POP AX
    RET
MANAGE_AMBULANCE ENDP

; displays both ambulances and their current statuses
DISPLAY_AMBULANCES PROC
    PUSH AX
    PUSH CX
    PUSH SI
    MOV SI, 0
    MOV CX, MAX_AMBULANCES
DISPLAY_AMB_LOOP:
    PRINT ambulanceWord
    MOV AX, SI
    INC AX
    CALL PRINT_NUMBER
    PRINT colonSpaceMsg
    MOV AL, ambulanceStatuses[SI]
    CALL PRINT_AMBULANCE_STATUS
    INC SI
    LOOP DISPLAY_AMB_LOOP
    POP SI
    POP CX
    POP AX
    RET
DISPLAY_AMBULANCES ENDP

PRINT_AMBULANCE_STATUS PROC
    CMP AL, 0
    JE AMB_AVAILABLE_TEXT
    CMP AL, 1
    JE AMB_BUSY_TEXT
    PRINT outServiceMsg
    RET
AMB_AVAILABLE_TEXT:
    PRINT availableMsg
    RET
AMB_BUSY_TEXT:
    PRINT busyMsg
    RET
PRINT_AMBULANCE_STATUS ENDP

; finds the first Available ambulance
FIND_AVAILABLE_AMB PROC
    PUSH CX
    PUSH SI
    MOV SI, 0
    MOV CX, MAX_AMBULANCES
FIND_AVAILABLE_LOOP:
    CMP ambulanceStatuses[SI], 0
    JE AVAILABLE_FOUND
    INC SI
    LOOP FIND_AVAILABLE_LOOP
    MOV AL, 0FFH
    JMP FIND_AVAILABLE_EXIT
AVAILABLE_FOUND:
    MOV AX, SI
FIND_AVAILABLE_EXIT:
    POP SI
    POP CX
    RET
FIND_AVAILABLE_AMB ENDP

; FEATURE 4 - dispatch the highest-priority Waiting patient
DISPATCH_PATIENT PROC
    PUSH AX
    PRINT dispatchHeadMsg
    ; first find an Available ambulance
    CALL FIND_AVAILABLE_AMB
    CMP AL, 0FFH
    JE DISPATCH_NO_AMB
    MOV selectedAmb, AL
    ; then find the best patient from the Waiting list
    CALL FIND_HIGHEST_WAITING
    CMP AL, 0FFH
    JE DISPATCH_NO_PATIENT
    MOV selectedPatient, AL
    MOV AL, selectedPatient
    MOV AH, selectedAmb
    CALL ASSIGN_DISPATCH
    JMP DISPATCH_EXIT
DISPATCH_NO_AMB:
    PRINT noAmbMsg
    JMP DISPATCH_EXIT
DISPATCH_NO_PATIENT:
    PRINT noWaitingMsg
DISPATCH_EXIT:
    POP AX
    RET
DISPATCH_PATIENT ENDP

; scans all Waiting patients and returns the highest-priority one
FIND_HIGHEST_WAITING PROC
    PUSH BX
    PUSH CX
    PUSH DX
    PUSH SI
    MOV selectedPatient, 0FFH
    MOV DX, 0          ;currenthighscore=0
    MOV SI, 0
    MOV CX, 0
    MOV CL, patientCount
    CMP CX, 0
    JE HIGHEST_SCAN_DONE
HIGHEST_SCAN_LOOP:
    ; check one patient in each loop
    CMP patientStatuses[SI], 1
    JNE HIGHEST_NEXT
    MOV BX, SI
    ADD BX, BX
    MOV AX, priorityScores[BX]
    CMP selectedPatient, 0FFH
    JE SELECT_HIGHER_PATIENT
    CMP AX, DX
    JBE HIGHEST_NEXT             ; equal score keeps the earlier patient
SELECT_HIGHER_PATIENT:
    MOV DX, AX
    MOV AX, SI
    MOV selectedPatient, AL
HIGHEST_NEXT:
    INC SI
    LOOP HIGHEST_SCAN_LOOP
HIGHEST_SCAN_DONE:
    MOV AL, selectedPatient
    POP SI
    POP DX
    POP CX
    POP BX
    RET
FIND_HIGHEST_WAITING ENDP

; connects the selected patient with the selected ambulance
ASSIGN_DISPATCH PROC
    PUSH AX
    PUSH BX
    PUSH SI
    MOV selectedPatient, AL
    MOV selectedAmb, AH
    ; save old values before making the dispatch
    CALL PUSH_DISPATCH_HISTORY

    MOV AX, 0
    MOV AL, selectedPatient
    MOV SI, AX
    ; patient becomes Dispatched
    MOV patientStatuses[SI], 2
    MOV AL, selectedAmb
    MOV assignedAmbulance[SI], AL
    MOV AX, 0
    MOV AL, selectedAmb
    MOV SI, AX
    ; ambulance becomes Busy
    MOV ambulanceStatuses[SI], 1

    MOV AX, 0
    MOV AL, selectedPatient
    MOV SI, AX
    MOV BX, SI
    ADD BX, BX
    PRINT dispatchMsg
    MOV AX, patientIDs[BX]
    CALL PRINT_NUMBER
    PRINT usingAmbMsg
    MOV AX, 0
    MOV AL, selectedAmb
    INC AX
    CALL PRINT_NUMBER
    PRINT priorityLabel
    MOV AX, priorityScores[BX]
    CALL PRINT_NUMBER
    POP SI
    POP BX
    POP AX
    RET
ASSIGN_DISPATCH ENDP

; uses a released ambulance for the next Waiting patient
AUTO_DISPATCH_FOR_AMB PROC
    PUSH AX
    MOV selectedAmb, AL         ;releasedambindx
    CALL FIND_HIGHEST_WAITING
    CMP AL, 0FFH
    JE AUTO_DISPATCH_EXIT
    MOV selectedPatient, AL ; saving patient index before PRINT
    PRINT autoDispatchMsg
    MOV AL, selectedPatient  ; restore patient index after PRINT
    MOV AH, selectedAmb
    CALL ASSIGN_DISPATCH
AUTO_DISPATCH_EXIT:
    POP AX
    RET
AUTO_DISPATCH_FOR_AMB ENDP

; FEATURE 5 - complete a trip and release the ambulance
COMPLETE_TRIP PROC
    PUSH AX
    PUSH BX
    PUSH CX
    PUSH SI
    PUSH DI
    PRINT completeHeadMsg
    PRINT completeAmbMsg
    CALL READ_NUMBER                          ;keptinax
    CMP AX, 1
    JB COMPLETE_BAD_INPUT ;in1/2
    CMP AX, MAX_AMBULANCES
    JA COMPLETE_BAD_INPUT
    DEC AX ;arindx
    MOV DI, AX ;ambindx
    ; only a Busy ambulance can complete a trip
    CMP ambulanceStatuses[DI], 1
    JNE COMPLETE_NOT_BUSY

    MOV SI, 0        ;pcount
    MOV CX, 0        ;lc
    MOV CL, patientCount
COMPLETE_FIND_PATIENT:
    ; find the patient currently using this ambulance
    CMP patientStatuses[SI], 2
    JNE COMPLETE_NEXT_PATIENT
    MOV AL, assignedAmbulance[SI]
    MOV BX, DI
    CMP AL, BL   ;a&slcdcmp
    JE COMPLETE_FOUND_PATIENT
COMPLETE_NEXT_PATIENT:
    INC SI
    LOOP COMPLETE_FIND_PATIENT
    JMP COMPLETE_NOT_BUSY

COMPLETE_FOUND_PATIENT:
    ; complete the patient trip and make the ambulance Available
    MOV patientStatuses[SI], 3
    MOV assignedAmbulance[SI], 0FFH
    MOV ambulanceStatuses[DI], 0
    PRINT tripDoneMsg
    MOV AX, DI                                     ;releasedambindx
    ; automatically serve the next Waiting patient
    CALL AUTO_DISPATCH_FOR_AMB
    JMP COMPLETE_EXIT
COMPLETE_BAD_INPUT:
    PRINT invalidInputMsg
    JMP COMPLETE_EXIT
COMPLETE_NOT_BUSY:
    PRINT notBusyMsg
COMPLETE_EXIT:
    POP DI
    POP SI
    POP CX
    POP BX
    POP AX
    RET
COMPLETE_TRIP ENDP

; FEATURE 6 - save the latest dispatch information for undo
PUSH_DISPATCH_HISTORY PROC
    PUSH AX
    PUSH SI
    PUSH DI
    MOV AX, 0
    MOV AL, historyTop
    CMP AL, MAX_HISTORY
    JB HISTORY_HAS_ROOM
    ; only the latest dispatch needs to be kept
    MOV AL, MAX_HISTORY-1
    MOV historyTop, AL
HISTORY_HAS_ROOM:
    MOV DI, AX
    ; save the patient and ambulance indexes
    MOV AL, selectedPatient
    MOV historyPatient[DI], AL
    MOV AL, selectedAmb
    MOV historyAmbulance[DI], AL
    MOV AX, 0
    MOV AL, selectedPatient
    MOV SI, AX          ;selectedpatindextosi
    ; save the old patient status and assignment
    MOV AL, patientStatuses[SI]
    MOV historyPrevPatient[DI], AL
    MOV AL, assignedAmbulance[SI]
    MOV historyPrevAssignment[DI], AL
    MOV AX, 0
    MOV AL, selectedAmb
    MOV SI, AX
    ; save the old ambulance status
    MOV AL, ambulanceStatuses[SI]
    MOV historyPrevAmbulance[DI], AL
    INC historyTop
    POP DI
    POP SI
    POP AX
    RET
PUSH_DISPATCH_HISTORY ENDP

; undo the latest active dispatch
UNDO_DISPATCH PROC
    PUSH AX
    PUSH BX
    PUSH SI
    PUSH DI
    PRINT undoHeadMsg
    ; check if an undo record is available
    CMP historyTop, 0
    JE UNDO_NO_HISTORY

    ; take the latest record from the software stack
    DEC historyTop
    MOV AX, 0
    MOV AL, historyTop
    MOV DI, AX
    MOV AX, 0
    MOV AL, historyPatient[DI]     ;patindex
    MOV SI, AX

    ; undo is allowed only while this dispatch is still active
    CMP patientStatuses[SI], 2
    JNE UNDO_INACTIVE
    MOV AL, assignedAmbulance[SI]
    CMP AL, historyAmbulance[DI]
    JNE UNDO_INACTIVE

    MOV BX, SI
    ADD BX, BX
    PRINT undoTargetMsg
    MOV AX, patientIDs[BX]
    CALL PRINT_NUMBER
    PRINT fromAmbMsg
    MOV AX, 0
    MOV AL, historyAmbulance[DI]
    INC AX
    CALL PRINT_NUMBER

    ; restore the patient's old information
    MOV AL, historyPrevPatient[DI]
    MOV patientStatuses[SI], AL
    MOV AL, historyPrevAssignment[DI]
    MOV assignedAmbulance[SI], AL

    ; restore the ambulance's old status
    MOV AX, 0
    MOV AL, historyAmbulance[DI]
    MOV SI, AX
    MOV AL, historyPrevAmbulance[DI]
    MOV ambulanceStatuses[SI], AL
    PRINT undoDoneMsg
    JMP UNDO_EXIT
UNDO_NO_HISTORY:
    PRINT noHistoryMsg
    JMP UNDO_EXIT
UNDO_INACTIVE:
    PRINT inactiveHistoryMsg
UNDO_EXIT:
    POP DI
    POP SI
    POP BX
    POP AX
    RET
UNDO_DISPATCH ENDP

; extra menu option for showing the current system totals
DISPLAY_SUMMARY PROC
    PUSH AX
    PUSH CX
    PUSH SI
    PRINT summaryHeadMsg

    MOV waitingTotal, 0
    MOV dispatchedTotal, 0
    MOV completedTotal, 0
    MOV SI, 0
    MOV CX, 0
    MOV CL, patientCount
    CMP CX, 0
    JE PATIENT_COUNTS_DONE
COUNT_PATIENT_LOOP:
    MOV AL, patientStatuses[SI]
    CMP AL, 1
    JE COUNT_WAITING
    CMP AL, 2
    JE COUNT_DISPATCHED
    CMP AL, 3
    JE COUNT_COMPLETED
    JMP COUNT_PATIENT_NEXT
COUNT_WAITING:
    INC waitingTotal
    JMP COUNT_PATIENT_NEXT
COUNT_DISPATCHED:
    INC dispatchedTotal
    JMP COUNT_PATIENT_NEXT
COUNT_COMPLETED:
    INC completedTotal
COUNT_PATIENT_NEXT:
    INC SI
    LOOP COUNT_PATIENT_LOOP

PATIENT_COUNTS_DONE:
    PRINT totalLabel
    MOV AX, 0
    MOV AL, patientCount
    CALL PRINT_NUMBER
    PRINT waitingCountMsg
    MOV AX, 0
    MOV AL, waitingTotal
    CALL PRINT_NUMBER
    PRINT dispatchCountMsg
    MOV AX, 0
    MOV AL, dispatchedTotal
    CALL PRINT_NUMBER
    PRINT completedCountMsg
    MOV AX, 0
    MOV AL, completedTotal
    CALL PRINT_NUMBER

    MOV availableTotal, 0
    MOV busyTotal, 0
    MOV outTotal, 0
    MOV SI, 0
    MOV CX, MAX_AMBULANCES
COUNT_AMB_LOOP:
    MOV AL, ambulanceStatuses[SI]
    CMP AL, 0
    JE COUNT_AVAILABLE
    CMP AL, 1
    JE COUNT_BUSY
    INC outTotal
    JMP COUNT_AMB_NEXT
COUNT_AVAILABLE:
    INC availableTotal
    JMP COUNT_AMB_NEXT
COUNT_BUSY:
    INC busyTotal
COUNT_AMB_NEXT:
    INC SI
    LOOP COUNT_AMB_LOOP

    PRINT availCountMsg
    MOV AX, 0
    MOV AL, availableTotal
    CALL PRINT_NUMBER
    PRINT busyCountMsg
    MOV AX, 0
    MOV AL, busyTotal
    CALL PRINT_NUMBER
    PRINT outCountMsg
    MOV AX, 0
    MOV AL, outTotal
    CALL PRINT_NUMBER
    PRINT historyCountMsg
    MOV AX, 0
    MOV AL, historyTop
    CALL PRINT_NUMBER

    POP SI
    POP CX
    POP AX
    RET
DISPLAY_SUMMARY ENDP

END MAIN
