CREATE OR REPLACE PROCEDURE spFmgGetCalendarEnt_h_custom(
	ipYear					HolidayTbl.Year%Type
	,ipEntityId				HolidayTbl.EntityId%Type:='SYSTEM'
	,ipEntityType			HolidayTbl.EntityType%Type:='S'
	,opFirstHalf    OUT     HolidayTbl.FirstHalf%Type
	,opSecondHalf   OUT     HolidayTbl.SecondHalf%Type
	,opWeekendBits  OUT     HolidayTbl.WeekEndBits%Type
)

AS

/*------------------------------------------------------------------------------------------
** This source is part of the Oracle FLEXCUBE Investor Servicing Software Product.
** Copyright © 2016  Oracle and/or its affiliates.  All rights reserved.
** 												
** No part of this work may be reproduced, stored in a retrieval system,
** adopted or transmitted in any form or by any means, electronic, mechanical, photographic, 
** graphic, optic recording or otherwise, translated in any language or computer language,
** without the prior written permission of Oracle and/or its affiliates.
** 
** 
** Oracle Financial Services Software Limited.
** Oracle Park, Off Western Express Highway,
** Goregaon (East),
** Mumbai - 400 063, India.
------------------------------------------------------------------------------------------

**Created by		:	Vazeem
**Creation Date		:	31-May-2016
**Purpose			:	Platform Calendar changes - HSBC

***********************************************************************
*/


tFirstHalf		HolidayTbl.FirstHalf%Type;
tSecondHalf		HolidayTbl.SecondHalf%Type;
tEntityId	    HolidayTbl.EntityId%Type;
tEntityType	    HolidayTbl.EntityType%Type;
tAMCId			FundDemographicsTbl.AMCId%Type;

Exsystem Exception;


BEGIN
	--FCIS_12.4.0.0.0$HSBCUKTA_R6-Sprint 8:: UKTA-2726 - Addition of BACS calendar ::Jyothi:: 13-Feb-2019:: Starts
	--If ipEntityType = 'P' Then
	--Pallavi : GDTA-9456, GDTA-9457 : MANCO Calendar 'f' : Start
	--If ipEntityType IN ('P','B') Then
	If ipEntityType IN ('P','B','f') Then
	--Pallavi : GDTA-9456, GDTA-9457 : MANCO Calendar 'f' : End
	--FCIS_12.4.0.0.0$HSBCUKTA_R6-Sprint 8:: UKTA-2726 - Addition of BACS calendar ::Jyothi:: 13-Feb-2019:: Ends
		pkgHolidayStructures.GetHolidayStrings(ipYear,ipEntityId,ipEntityType,opFirstHalf,opSecondHalf,opWeekendBits);
		
		If opFirstHalf is null Then
			pkgHolidayStructures.GetHolidayStrings(ipYear,'SYSTEM','S',opFirstHalf,opSecondHalf,opWeekendBits);
		End If;
		
		pkgExtensibility.PR_SET_SKIP_KERNEL;
		
	End IF;
	

EXCEPTION
	WHEN OTHERS THEN
		opFirstHalf:='';
		opSecondHalf:='';
		opWeekendBits:='';
		RETURN;
END spFmgGetCalendarEnt_h_custom;
/
