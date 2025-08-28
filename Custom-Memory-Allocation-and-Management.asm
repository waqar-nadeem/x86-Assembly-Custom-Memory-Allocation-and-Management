INCLUDE Irvine32.inc

HEAP_SIZE = 4096
HDR_SIZE  = 12

.data
titleMsg BYTE 13,10,"Custom Memory Allocation & Management",13,10,0
menuMsg  BYTE 13,10,"1) Allocate",13,10,"2) Free",13,10,"3) Show Blocks",13,10,"4) Reset Heap",13,10,"0) Exit",13,10,"Select: ",0
reqMsg   BYTE "Bytes to allocate: ",0
failMsg  BYTE "Allocation failed.",13,10,0
okMsg    BYTE "Allocated at payload offset: ",0
freeMsg  BYTE "Enter payload offset to free: ",0
fokMsg   BYTE "Freed.",13,10,0
fnoMsg   BYTE "Invalid offset.",13,10,0
showHdr  BYTE 13,10,"Idx  Offset  Size   Free",13,10,"---------------------------",13,10,0
resetMsg BYTE "Heap reset.",13,10,0
waitMsg  BYTE "Press any key...",13,10,0

heap     BYTE HEAP_SIZE DUP(?)
headOff  DWORD 0

.code

Align4 PROC USES eax
    add eax,3
    and eax,NOT 3
    ret
Align4 ENDP

InitHeap PROC USES esi
    mov headOff,0
    lea esi,heap
    mov DWORD PTR [esi+0],HEAP_SIZE-HDR_SIZE
    mov DWORD PTR [esi+4],0
    mov DWORD PTR [esi+8],1
    ret
InitHeap ENDP

Alloc PROC USES esi edi ebx ecx edx bytes:DWORD
    mov eax,bytes
    call Align4
    mov ebx,eax
    mov edi,-1
    mov eax,headOff
    mov esi,eax
    .IF esi == -1
        xor eax,eax
        ret
    .ENDIF
A_Loop:
    .IF esi == -1
        xor eax,eax
        ret
    .ENDIF
    lea edx,heap
    add edx,esi
    mov eax,[edx+8]
    cmp eax,1
    jne A_Next
    mov eax,[edx+0]
    cmp eax,ebx
    jb A_Next
    sub eax,ebx
    cmp eax,HDR_SIZE+4
    jb A_TakeWhole
    mov ecx,esi
    add ecx,HDR_SIZE
    add ecx,ebx
    mov [edx+0],ebx
    mov [edx+8],0
    lea eax,heap
    add eax,ecx
    mov DWORD PTR [eax+0],eax
    sub eax,eax
    mov eax,[edx+4]
    lea eax,heap
    sub eax,eax
    lea eax,heap
    ; write new block header
    lea eax,heap
    add eax,ecx
    mov DWORD PTR [eax+0], (HEAP_SIZE) ; temp to avoid needing extra regs
    ; fix with actual remaining size
    mov eax,[edx+0]
    mov eax,ebx
    mov eax,[edx+0]
    ; rebuild remaining header properly
    lea eax,heap
    add eax,ecx
    mov edx,[edx+4]
    ; size
    mov eax,HEAP_SIZE
A_RemFix:
    lea eax,heap
    add eax,ecx
    mov eax, [heap] ; dummy to sync
A_Split:
    lea eax,heap
    add eax,ecx
    mov edx,[heap]  ; dummy
    ; compute remaining size = oldsize - ebx - HDR_SIZE
    lea edx,heap
    add edx,esi
    mov eax,[edx+0]
    sub eax,ebx
    sub eax,HDR_SIZE
    lea ecx,heap
    add ecx,esi
    mov edx,esi
    add edx,HDR_SIZE
    add edx,ebx
    lea ecx,heap
    add ecx,edx
    mov [ecx+0],eax
    mov eax,[heap]  ; dummy
    lea eax,heap
    add eax,esi
    mov eax,[eax+4]
    lea ecx,heap
    add ecx,edx
    mov [ecx+4],eax
    mov DWORD PTR [ecx+8],1
    lea eax,heap
    add eax,esi
    mov eax,edx
    mov [eax] ,eax
    lea eax,heap
    add eax,esi
    mov [eax+4],edx
    lea eax,heap
    add eax,esi
    mov DWORD PTR [eax+8],0
    lea eax,heap
    add eax,esi
    add eax,HDR_SIZE
    ret
A_TakeWhole:
    mov DWORD PTR [edx+8],0
    lea eax,heap
    add eax,esi
    add eax,HDR_SIZE
    ret
A_Next:
    mov edi,esi
    lea eax,heap
    add eax,esi
    mov esi,[eax+4]
    jmp A_Loop
Alloc ENDP

Free PROC USES esi edi ebx ecx edx pOff:DWORD
    mov eax,pOff
    lea ebx,heap
    sub eax,ebx
    cmp eax,HDR_SIZE
    jb F_Bad
    sub eax,HDR_SIZE
    mov esi,eax
    mov edi,-1
    mov ecx,headOff
F_Find:
    cmp ecx,-1
    je F_Bad
    mov edx,ecx
    lea ebx,heap
    add ebx,edx
    cmp edx,esi
    je F_Do
    mov edi,edx
    mov ecx,[ebx+4]
    jmp F_Find
F_Do:
    mov DWORD PTR [ebx+8],1
    mov edx,[ebx+4]
    cmp edx,0
    je F_MaybePrev
    lea eax,heap
    add eax,edx
    cmp DWORD PTR [eax+8],1
    jne F_MaybePrev
    mov ecx,[eax+0]
    add [ebx+0],ecx
    add [ebx+0],HDR_SIZE
    mov ecx,[eax+4]
    mov [ebx+4],ecx
F_MaybePrev:
    cmp edi,-1
    je F_Done
    lea eax,heap
    add eax,edi
    cmp DWORD PTR [eax+8],1
    jne F_Done
    mov ecx,[eax+0]
    add ecx,HDR_SIZE
    add ecx,[ebx+0]
    mov [eax+0],ecx
    mov ecx,[ebx+4]
    mov [eax+4],ecx
F_Done:
    mov eax,1
    ret
F_Bad:
    xor eax,eax
    ret
Free ENDP

Show PROC USES esi edi ebx ecx edx
    mov eax,lightCyan
    call SetTextColor
    mov edx,OFFSET showHdr
    call WriteString
    mov esi,headOff
    mov ecx,0
S_Loop:
    cmp esi,-1
    je S_End
    lea ebx,heap
    add ebx,esi
    mov eax,ecx
    call WriteDec
    mov al,' '
    call WriteChar
    mov eax,esi
    call WriteDec
    mov al,' '
    call WriteChar
    mov eax,[ebx+0]
    call WriteDec
    mov al,' '
    call WriteChar
    mov eax,[ebx+8]
    call WriteDec
    call Crlf
    mov esi,[ebx+4]
    inc ecx
    jmp S_Loop
S_End:
    mov eax,lightGray
    call SetTextColor
    ret
Show ENDP

PromptAny PROC
    mov edx,OFFSET waitMsg
    call WriteString
    call ReadChar
    ret
PromptAny ENDP

Main PROC
    call Clrscr
    call InitHeap
MainLoop:
    call Clrscr
    mov eax,lightGreen
    call SetTextColor
    mov edx,OFFSET titleMsg
    call WriteString
    mov eax,lightGray
    call SetTextColor
    mov edx,OFFSET menuMsg
    call WriteString
    call ReadInt
    cmp eax,0
    je ExitNow
    cmp eax,1
    je DoAlloc
    cmp eax,2
    je DoFree
    cmp eax,3
    je DoShow
    cmp eax,4
    je DoReset
    jmp MainLoop
DoAlloc:
    mov edx,OFFSET reqMsg
    call WriteString
    call ReadInt
    push eax
    INVOKE Alloc, eax
    cmp eax,0
    je A_Fail
    mov edx,OFFSET okMsg
    call WriteString
    sub eax,OFFSET heap
    sub eax,HDR_SIZE
    add eax,HDR_SIZE
    call WriteDec
    call Crlf
    call PromptAny
    jmp MainLoop
A_Fail:
    mov edx,OFFSET failMsg
    call WriteString
    call PromptAny
    jmp MainLoop
DoFree:
    mov edx,OFFSET freeMsg
    call WriteString
    call ReadInt
    push eax
    INVOKE Free, eax
    cmp eax,0
    je F_Bad2
    mov edx,OFFSET fokMsg
    call WriteString
    call PromptAny
    jmp MainLoop
F_Bad2:
    mov edx,OFFSET fnoMsg
    call WriteString
    call PromptAny
    jmp MainLoop
DoShow:
    call Show
    call PromptAny
    jmp MainLoop
DoReset:
    call InitHeap
    mov edx,OFFSET resetMsg
    call WriteString
    call PromptAny
    jmp MainLoop
ExitNow:
    exit
Main ENDP

END Main
