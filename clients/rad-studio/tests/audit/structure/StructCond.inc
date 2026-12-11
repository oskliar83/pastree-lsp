// Included by StructCond.pas: a define made in an include file reaches the
// unit that includes it.
{$DEFINE COND_FROM_INC}{@defInc}
{$IFDEF COND_FROM_INC}
const CIncLive = 1;{@incLive}
{$ELSE}
const CIncDead = 0;{@incDead}
{$ENDIF}
