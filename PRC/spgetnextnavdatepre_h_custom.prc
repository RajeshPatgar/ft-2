CREATE OR REPLACE PROCEDURE spGetNextNAVDatePre_h_Custom
(
 ipFundID        	IN  		FundDemographicsTbl.FundID%TYPE,
 ipAppDate       	IN  		SysParamTbl.DateToday%TYPE,
 ipModuleID      	IN  		UnitholderTbl.ModuleID%TYPE,
 opNextPriceDate 	IN OUT 		SysParamTbl.DateToday%TYPE,
 opLinearPricing 	IN OUT 		BOOLEAN,
 opLastPriceDate 	IN OUT 		SysParamTbl.DateToday%TYPE,
 opNextPriceDay  	IN OUT 		BOOLEAN,
 opAdhocPriceDay 	IN OUT 		BOOLEAN,
 opErrorCode     	IN OUT 		AMInterfaceErrorLogTbl.ErrorCode%TYPE,
 opErrorDesc     	IN OUT 		AMInterfaceErrorLogTbl.ErrorDescription%TYPE,
 opErrorNo       	IN OUT 		AMInterfaceErrorLogTbl.ErrorNumber%TYPE,
 opTableName     	IN OUT 		AMInterfaceErrorLogTbl.TableName%TYPE,
 opSubRoutine    	IN OUT 		AMInterfaceErrorLogTbl.SubRoutineName%TYPE,
 ipCalledFrom    	IN OUT 		VARCHAR2 
)
IS
/***************************************************************************
**
**  This source is part of the Oracle FLEXCUBE Investor Services Software System
**  and is copyrighted by Oracle Financial Services Software Limited.
**
**  All rights reserved.  No part of this work may be reproduced,
**  stored in a retrieval system, adopted or transmitted in any form or
**  by any means, electronic, mechanical, photographic, graphic,
**  optic recording or otherwise, translated in any language or
**  computer language, without the prior written permission of
**  Oracle Financial Services Software Limited.
**
**  Oracle Financial Services Software Limited.
**  10-11, SDF I, SEEPZ, Andheri (East),
**  Mumbai - 400 096.
**  India
**
**  Copyright © 1995 - 2017 Oracle Financial Services Software Limited.
**  Package Name 	   	: spGetNextNAVDatePre_h_Custom
**  Written by          : chandana,sumit
**  Date of creation    : 14-06-2016
** 	Release				: FCIS_12.1.0.0.0$HSBCHK_R1 :: HSBC J2EE Upgrade
**
**  Last Modified By    : 
**  Last modified on    : 
**  Last modified on    : 
**	Reason				: 
**
****************************************************************************/
tfundpriceholreq	ClientctryTbl.FunctionApplicable%Type;
tExists				VARCHAR2 (1); -- FCIS_12.1.0.0.0$HSBCHK_R3 :: IUT :: #453 :: Nagaraju B :: 21-Apr-2017

PROCEDURE DBG(P_MSG VARCHAR2) 
IS
	L_MSG     VARCHAR2(32767);
BEGIN
	L_MSG := 'spGetNextNAVDatePre_h_Custom ==>'||P_MSG;
	DEBUG.PR_DEBUG('UT' ,L_MSG);
END DBG;

BEGIN
    Dbg ('ipAppDate ' || ipAppDate);
    Dbg ('ipCalledFrom ' || ipCalledFrom);
    
    spCmnCheckClientCtry ('FUNDPRICEHOLREQ', tfundpriceholreq, ipModuleID);
	IF tfundpriceholreq <> 0 THEN
		--FCIS_12.1.0.0.0$HSBCHK_R3 :: IUT :: #453 :: Nagaraju B :: 21-Apr-2017 ::  Start
		BEGIN
			SELECT	NULL
			INTO 	tExists
			FROM 	FundPriceHolidayTbl_Custom p
			WHERE 	p.FundID 			= ipFundID
			AND 	p.Permanent 		= 0
			AND 	p.FundPriceHoliday	= ipAppDate;
		EXCEPTION
			WHEN NO_DATA_FOUND THEN
				ipCalledFrom := '~';
		END;
		--FCIS_12.1.0.0.0$HSBCHK_R3 :: IUT :: #453 :: Nagaraju B :: 21-Apr-2017 ::  End
	ELSE
		ipCalledFrom := 'B';
	END IF;
	Dbg ('ipCalledFrom : ' || ipCalledFrom);
	--FCIS_14.4.0.0.0$HSBCHK_Sprint_6.4::Deepthi Kamal::GLOBALTA-13677::30-Jun-2022::Start
	DBG('HITTING RELAXATION OF HWM PARAMETERISATION RULES - BULK UPLOAD');
	pkgCustomUtils_Custom.spRemoveErrorCodeFromOVPKS('E-HWMNOTMAINT', 'HWM is not maintained for the Fund');
	--FCIS_14.4.0.0.0$HSBCHK_Sprint_6.4::Deepthi Kamal::GLOBALTA-13677::30-Jun-2022::End
EXCEPTION
	WHEN OTHERS THEN
		Dbg ('spGetNextNAVDatepre_h_custom ' || SUBSTR (SQLERRM, 1, 70));
		opErrorCode     := 'E-SQLERR';
		opErrorDesc     := SUBSTR (SQLERRM, 1, 70);
		opErrorNo       := 20054;
END spGetNextNAVDatePre_h_Custom;
/