CREATE OR REPLACE PROCEDURE spGetPseudoSwitchLag_h_Custom(ipFromFund      		IN VARCHAR2,
														ipToFund        		IN VARCHAR2,
														opLag           		OUT NUMBER,
														opFlag          		OUT VARCHAR2,
														opCalendarBasis 		OUT VARCHAR2,
														opDateDerivationBasic 	In Out Varchar2,
														ipGetSettlementDate		Boolean Default False
														) IS
	/******************************************************************************************
    **
    ** This source is part of the Oracle FLEXCUBE Investor Servicing Software System and is
    **   copyrighted by Oracle Financial Services Software Limited.
    **  All rights reserved.  No part of this work may be reproduced,
    **  stored in a retrieval system, adopted or transmitted in any form or
    **  by any means, electronic, mechanical, photographic, graphic,
    **  optic recording or otherwise, translated in any language or
    **  computer language, without the prior written permission of
    **  Oracle Financial Services Software Limited.
    **
    **  Oracle Financial Services Software Limited.
    **  10-11, SDF I, SEEPZ, Andheri (East),
    **  MUMBAI - 400 096.
    **  INDIA
    **
    **  Copyright © 2016 by
    **  Oracle Financial Services Software Limited.
    **
    **  Procedure Name        :  spGetPseudoSwitchLag_h_Custom
    **  Written by            :  V.M.Harini
    **  Date of creation      :  08-03-2016
    **  Reason                :  HSBC FCIS 6.5 CR-2370.Deriving the Pseudo-switch IN (SI) price date based on the Pseudo-switch OUT's (SO) price date frequency and Pseudo-switch Lag maintained.
    **
    **  Last Modified By     : Salonee Madan
    **  Last modified on     : 20-Mar-2016
    **  Reason               : FCIS_12.1.0.0.0$HSBCHK_R1 - HSBC Migration :: changed the query with kernel data structure
    Purpose : It is used to get lag and calendar of PseudoSwitchLag Details
    ********************************************************************************************/
	--PseudoSwitchLagTbl changed to PseudoSwitchLagDetTbl
	tFromFundFamily Funddemographicstbl.FundFamily%TYPE;
	tToFundFamily   Funddemographicstbl.FundFamily%TYPE;
	tSwitchLag      PseudoSwitchLagDetTbl.SwitchLag%TYPE;
	tPSLagOption    PseudoSwitchLagDetTbl.PSLagOption%TYPE;
	tCalendarBasis  PseudoSwitchLagDetTbl.CalendarBasis%TYPE;
	tDerivationIndicator	PseudoSwitchLagHdrTbl_Custom.DerivationIndicator%Type;
	--Pankaj R5 START
	tFromFundGroup		groupdefinitiondettbl.GroupID%TYPE;
	tToFundGroup	groupdefinitiondettbl.GroupID%TYPE;
	tFromLegalEntity	FundDemographicsTbl.legalentity%type;
	tToLegalEntity	FundDemographicsTbl.legalentity%type;
	--Pankaj R5 End
	

	PROCEDURE dbg(p_msg VARCHAR2) IS
		l_msg VARCHAR2(32767);
	BEGIN
		l_msg := 'spGetPseudoSwitchLag_h_Custom ==>' || p_msg;
		debug.pr_debug('UT', l_msg);
	END dbg;

BEGIN
	dbg('Inside spGetPseudoSwitchLag:' || ipFromFund || '::' || ipToFund);
	DBG('OFSHK1 tPSLagOption:'||tPSLagOption);
	--FUND
	IF NOT ipGetSettlementDate THEN
	BEGIN
		SELECT a.SwitchLag, a.PSLagOption, a.CalendarBasis, b.DerivationIndicator
		  INTO tSwitchLag, tPSLagOption, tCalendarBasis, tDerivationIndicator
		  FROM PseudoSwitchLagDetTbl a, PseudoSwitchLagHdrTbl_Custom b
		 WHERE a.FromFundFamilyOrFund = ipFromFund
		   AND a.ToFundFamilyOrFund = ipToFund
		   And a.FundOrFundFamily = b.FundOrFundFamily
		   And a.AMCID = b.AMCID
			  --AND     Authtype            = 'A'
		   And b.AMCID = (Select AMCID From FundDemographicsTbl Where FundID = ipFromFund And LatestRule <> 0)
		   And a.FundOrFundFamily = 'F'
		   AND EXISTS (SELECT 1
				  FROM PseudoSwitchLagHdrTbl b
				 WHERE b.AMCID = a.AMCID
				   AND b.FundOrFundFamily = a.FundOrFundFamily
				   AND b.Auth_Stat = 'A'
				   AND b.Once_Auth = 'Y'
				   AND b.Record_Stat = 'O')
		   --AND SwitchLag <> '-1'-- it can be neagtive now R5 PRE_ITR Tanmay --1
		   ; --Jose@HSBC FCIS6.5 UAT/2276
	EXCEPTION
		WHEN NO_DATA_FOUND THEN
			tPSLagOption := 'N';
	END;

    --Fund Group
	IF tPSLagOption = 'N' THEN
		Begin
			DBG('OFSHK2 tPSLagOption:'||tPSLagOption);		
			Select groupid into tFromFundGroup 
			from groupdefinitiondettbl b
			where FundID = ipFromFund
			and exists (select 1 
						from groupdefinitionhdrtbl_custom c
						where c.groupid = b.groupid
						and c.ruleeffectivedate = b.ruleeffectivedate
						and c.switchgrp <> 0
						)
			and Ruleeffectivedate = (Select Max(RuleEffectiveDate) 
									from groupdefinitiondettbl a
									where a.groupid = b.groupid
									--and a.fundid = b.fundid --Jaison HSBC R5 IUT1#263
									);

			Select groupid into tToFundGroup from groupdefinitiondettbl b
			where FundID = ipToFund
			 and exists (select 1 from groupdefinitionhdrtbl_custom c
						 where c.groupid = b.groupid
						  and c.ruleeffectivedate = b.ruleeffectivedate
						  and c.switchgrp <> 0
						)
			 and Ruleeffectivedate = (Select Max(RuleEffectiveDate) from groupdefinitiondettbl a
									  where a.groupid = b.groupid
										--and a.fundid = b.fundid --Jaison HSBC R5 IUT1#263
										);
		Exception
			When Others Then
				tPSLagOption := 'N';
		End;
								
		BEGIN
			--FCIS_14.4.0.0.0$HSBCMINT :: Notional Switch :: 05-May-2022 :: Starts
			-- SELECT a.SwitchLag, a.PSLagOption, a.CalendarBasis, b.DerivationIndicator
			  -- INTO tSwitchLag, tPSLagOption, tCalendarBasis, tDerivationIndicator
			  -- FROM PseudoSwitchLagDetTbl a, PseudoSwitchLagHdrTbl_Custom b
			 -- WHERE FromFundFamilyOrFund = tFromFundGroup
			   -- AND ToFundFamilyOrFund = tToFundGroup
			   -- And a.FundOrFundFamily = b.FundOrFundFamily
			   -- And a.AMCID = b.AMCID
				  -- --AND  Authtype              = 'A'
			   -- And b.AMCID = (Select AMCID From FundDemographicsTbl Where FundID = ipFromFund And LatestRule <> 0)
			   -- And a.FundOrFundFamily = 'FG'
			   -- AND EXISTS (SELECT 1
					  -- FROM PseudoSwitchLagHdrTbl b
					 -- WHERE b.AMCID = a.AMCID
					   -- AND b.FundOrFundFamily = a.FundOrFundFamily
					   -- AND b.Auth_Stat = 'A'
					   -- AND b.Once_Auth = 'Y'
					   -- AND b.Record_Stat = 'O')
			  -- -- AND SwitchLag <> '-1'-- it can be negayive now.--4
			  -- ; --Jose@HSBC FCIS6.5 UAT/2276
			SELECT a.SwitchLag, a.PSLagOption, a.CalendarBasis, b.DerivationIndicator
			INTO tSwitchLag, tPSLagOption, tCalendarBasis, tDerivationIndicator
			FROM PseudoSwitchLagDetTbl a, PseudoSwitchLagHdrTbl_Custom b
			WHERE FROMFundFamilyOrFund IN	(SELECT GroupID 
											FROM groupdefinitiondettbl b1
											WHERE FundID = ipFROMFund
											AND EXISTS  (SELECT 1 
														FROM GROUPDEFINITIONHDRTBL_CUSTOM C
														WHERE C.GroupID = b1.GroupID
														AND C.RuleEffectiveDate = b1.RuleEffectiveDate
														AND C.SwitchGrp <> 0
														)
											AND RuleEffectiveDate = (SELECT Max(RuleEffectiveDate) 
																	FROM GROUPDEFINITIONDETTBL a1
																	WHERE a1.GroupID = b1.GroupID
																	)
											)
			AND ToFundFamilyOrFund IN(SELECT GroupID 
										FROM GROUPDEFINITIONDETTBL b2
										WHERE FundID = ipToFund
										AND EXISTS  (SELECT 1 
													FROM GROUPDEFINITIONHDRTBL_CUSTOM C1
													WHERE C1.GroupID = b2.GroupID
													AND C1.RuleEffectiveDate = b2.RuleEffectiveDate
													AND C1.SwitchGrp <> 0
													)
										AND RuleEffectiveDate = (SELECT Max(RuleEffectiveDate) 
																FROM GROUPDEFINITIONDETTBL a2
																WHERE a2.GroupID = b2.GroupID
																)
										)
			AND a.FundOrFundFamily = b.FundOrFundFamily
			AND a.AMCID = b.AMCID
			--Changes to remove AMCID CHeck Starts
			--AND b.AMCID = (SELECT AMCID FROM FundDemographicsTbl WHERE FundID = ipFROMFund AND LatestRule <> 0)
			--Changes to remove AMCID CHeck Ends
			AND a.FundOrFundFamily = 'FG'
			AND EXISTS  (SELECT 1
			FROM PseudoSwitchLagHdrTbl b3
			WHERE b3.AMCID = a.AMCID
			AND b3.FundOrFundFamily = a.FundOrFundFamily
			AND b3.Auth_Stat = 'A'
			AND b3.Once_Auth = 'Y'
			AND b3.Record_Stat = 'O');
		--FCIS_14.4.0.0.0$HSBCMINT :: Notional Switch :: 05-May-2022 :: Ends
		EXCEPTION
			WHEN NO_DATA_FOUND THEN
				tPSLagOption := 'N';
		END;
		
	END IF;
	
	--Fund Family
	IF tPSLagOption = 'N' THEN
	DBG('OFSHK3 tPSLagOption:'||tPSLagOption);	
	
		SELECT FundFamily
		  INTO tFromFundFamily
		  FROM FundDemographicsTbl
		 WHERE FundID = ipFromFund
		   AND Latestrule <> 0;
	
		SELECT FundFamily
		  INTO tToFundFamily
		  FROM FundDemographicsTbl
		 WHERE FundID = ipToFund
		   AND Latestrule <> 0;
	
		BEGIN
			SELECT a.SwitchLag, a.PSLagOption, a.CalendarBasis, b.DerivationIndicator
			  INTO tSwitchLag, tPSLagOption, tCalendarBasis, tDerivationIndicator
			  FROM PseudoSwitchLagDetTbl a, PseudoSwitchLagHdrTbl_Custom b
			 WHERE FromFundFamilyOrFund = tFromFundFamily
			   AND ToFundFamilyOrFund = tToFundFamily
			   And a.FundOrFundFamily = b.FundOrFundFamily
			   And a.AMCID = b.AMCID
				  --AND  Authtype              = 'A'
			   And b.AMCID = (Select AMCID From FundDemographicsTbl Where FundID = ipFromFund And LatestRule <> 0)
			   And a.FundOrFundFamily = 'FF'
			   AND EXISTS (SELECT 1
					  FROM PseudoSwitchLagHdrTbl b
					 WHERE b.AMCID = a.AMCID
					   AND b.FundOrFundFamily = a.FundOrFundFamily
					   AND b.Auth_Stat = 'A'
					   AND b.Once_Auth = 'Y'
					   AND b.Record_Stat = 'O')
			   --AND SwitchLag <> '-1' it can be neagtive now R5 PRE_ITR Tanmay --2
			   ; --Jose@HSBC FCIS6.5 UAT/2276
		EXCEPTION
			WHEN NO_DATA_FOUND THEN
				tPSLagOption := 'N';
		END;
	
	END IF;
	
	--Fund legal entity
	IF tPSLagOption = 'N' THEN
	DBG('OFSHK4 tPSLagOption:'||tPSLagOption);		
		SELECT LegalEntity
		  INTO tFromLegalEntity
		  FROM FundDemographicsTbl
		 WHERE FundID = ipFromFund
		   AND Latestrule <> 0;
	
		SELECT LegalEntity
		  INTO tToLegalEntity
		  FROM FundDemographicsTbl
		 WHERE FundID = ipToFund
		   AND Latestrule <> 0;
	
		BEGIN
			SELECT a.SwitchLag, a.PSLagOption, a.CalendarBasis, b.DerivationIndicator
			  INTO tSwitchLag, tPSLagOption, tCalendarBasis, tDerivationIndicator
			  FROM PseudoSwitchLagDetTbl a, PseudoSwitchLagHdrTbl_Custom b
			 WHERE FromFundFamilyOrFund = tFromLegalEntity
			   AND ToFundFamilyOrFund = tToLegalEntity
			   And a.FundOrFundFamily = b.FundOrFundFamily
			   And a.AMCID = b.AMCID
				  --AND  Authtype              = 'A'
			   And b.AMCID = (Select AMCID From FundDemographicsTbl Where FundID = ipFromFund And LatestRule <> 0)
			   And a.FundOrFundFamily = 'G'
			   AND EXISTS (SELECT 1
					  FROM PseudoSwitchLagHdrTbl b
					 WHERE b.AMCID = a.AMCID
					   AND b.FundOrFundFamily = a.FundOrFundFamily
					   AND b.Auth_Stat = 'A'
					   AND b.Once_Auth = 'Y'
					   AND b.Record_Stat = 'O')
			 -- AND SwitchLag <> '-1' it can be neagtive now R5 PRE_ITR Tanmay --3
			  ; --Jose@HSBC FCIS6.5 UAT/2276
		EXCEPTION
			WHEN NO_DATA_FOUND THEN
				tPSLagOption := 'N';
		END;
	
	END IF;


	dbg('Returning lags:' || tSwitchLag || '::' || tPSLagOption || '::' || tCalendarBasis);
	--Jose@HSBC FCIS6.5 UAT/2191 starts
	--opLag           := tSwitchLag;
	opLag := NVL(tSwitchLag, 0);
	--Jose@HSBC FCIS6.5 UAT/2191 ends
	opFlag          := tPSLagOption;
	opCalendarBasis := tCalendarBasis;
	opDateDerivationBasic := tDerivationIndicator; --T - Txn Date, P - Price Date
	END IF;--MASTER
	
	IF  ipGetSettlementDate Then
		Dbg('Deriving settlement lag starts');
		--Fund
		BEGIN
			
			SELECT SwitchLag, PSLagOption, CalendarBasis
			INTO tSwitchLag, tPSLagOption, tCalendarBasis
			FROM PseudoSwitchLagDetTbl_Custom a
			WHERE FromFundFamilyOrFund = ipFromFund
			AND ToFundFamilyOrFund = ipToFund
			And a.AMCID = (Select AMCID From FundDemographicsTbl Where FundID = ipFromFund And LatestRule <> 0)
			And a.FundOrFundFamily = 'F'
			;
		EXCEPTION 
			WHEN NO_DATA_FOUND THEN
				 tPSLagOption := 'N';
		END;
		Dbg('Lag from fund::: ' || tSwitchLag);

		--Fund Group
		IF tPSLagOption = 'N' THEN
	DBG('OFSHK5 tPSLagOption:'||tPSLagOption);					
			Begin
				SELECT GROUPID 
				INTO TFromFUNDGROUP 
				FROM GROUPDEFINITIONDETTBL B
				WHERE FUNDID = IPFROMFUND
				AND 
					EXISTS (SELECT 1 FROM GROUPDEFINITIONHDRTBL_CUSTOM C
							WHERE C.GROUPID = B.GROUPID
							AND C.RULEEFFECTIVEDATE = B.RULEEFFECTIVEDATE
							AND C.SWITCHGRP <> 0
							)
				AND RULEEFFECTIVEDATE = (SELECT MAX(RULEEFFECTIVEDATE) 
										FROM GROUPDEFINITIONDETTBL A 
										WHERE A.GROUPID = B.GROUPID 
										--AND A.FUNDID = B.FUNDID --Jaison HSBC R5 IUT1#263
										);

				SELECT GROUPID 
				INTO TTOFUNDGROUP 
				FROM GROUPDEFINITIONDETTBL B
				WHERE FUNDID = IPTOFUND
				AND 
				EXISTS (SELECT 1 FROM GROUPDEFINITIONHDRTBL_CUSTOM C
						WHERE C.GROUPID = B.GROUPID
						AND C.RULEEFFECTIVEDATE = B.RULEEFFECTIVEDATE
						AND C.SWITCHGRP <> 0
						)
				AND RULEEFFECTIVEDATE = (SELECT MAX(RULEEFFECTIVEDATE) 
										FROM GROUPDEFINITIONDETTBL A 
										WHERE A.GROUPID = B.GROUPID 
										--AND A.FUNDID = B.FUNDID --Jaison HSBC R5 IUT1#263
										);
			Exception
				When Others Then
					tPSLagOption := 'N';
			End;
			
			BEGIN
				SELECT SwitchLag, PSLagOption, CalendarBasis
				INTO tSwitchLag, tPSLagOption, tCalendarBasis
				FROM PseudoSwitchLagDetTbl_Custom a
				WHERE FromFundFamilyOrFund = TFromFUNDGROUP
				AND ToFundFamilyOrFund = tToFundGroup
				--Changes to remove AMCID CHeck Starts
				--And a.AMCID = (Select AMCID From FundDemographicsTbl Where FundID = ipFromFund And LatestRule <> 0)
				--Changes to remove AMCID CHeck Ends
				And a.FundOrFundFamily = 'FG'
				;
				
				Dbg('Lag from fud group :: ' || tSwitchLag);
			EXCEPTION
				WHEN NO_DATA_FOUND THEN
				tPSLagOption := 'N';
			END;

		END IF;
		
		Dbg('Going to check fund family');
		--Fund Family
		IF tPSLagOption = 'N' THEN
	DBG('OFSHK6 tPSLagOption:'||tPSLagOption);							
			SELECT FundFamily
				INTO tFromFundFamily
			FROM FundDemographicsTbl
			WHERE FundID = ipFromFund
			AND Latestrule <> 0;
         	BEGIN--Manisha HSBC R6: IUT#207
			SELECT FundFamily
				INTO tToFundFamily
			FROM FundDemographicsTbl
			WHERE FundID = ipToFund
			AND Latestrule <> 0;
		--Manisha HSBC R6: IUT#207 : Start
	    	 EXCEPTION 
	          	WHEN OTHERS THEN
		 		 tToLegalEntity:= NULL;
	     	 END;
		--Manisha HSBC R6: IUT#207 : End

			Dbg('Fund Families: ' || tFromFundFamily || ' : ' || tToFundFamily);
	  
		   BEGIN
				SELECT SwitchLag, PSLagOption, CalendarBasis
					INTO tSwitchLag, tPSLagOption, tCalendarBasis
				FROM PseudoSwitchLagDetTbl_Custom a
				WHERE FromFundFamilyOrFund = tFromFundFamily
				AND ToFundFamilyOrFund = tToFundFamily
				And a.AMCID = (Select AMCID From FundDemographicsTbl Where FundID = ipFromFund And LatestRule <> 0)
				And a.FundOrFundFamily = 'FF'
				;
		   EXCEPTION
				WHEN NO_DATA_FOUND THEN
				tPSLagOption := 'N';
		   END;
		END IF;

		--Fund legal entity
		IF tPSLagOption = 'N' THEN
			Dbg('Checking legal entity..');
	DBG('OFSHK7 tPSLagOption:'||tPSLagOption);										
			SELECT LegalEntity
				INTO tFromLegalEntity
			FROM FundDemographicsTbl
			WHERE FundID = ipFromFund
			AND Latestrule != 0;
     		 BEGIN--Manisha HSBC R6: IUT#207
			SELECT LegalEntity
				INTO tToLegalEntity
			FROM FundDemographicsTbl
			WHERE FundID = ipToFund
			AND Latestrule != 0;
		--Manisha HSBC R6: IUT#207 : Start
	    	 EXCEPTION 
	          	WHEN OTHERS THEN
		 		 tToLegalEntity:= NULL;
	     	 END;
		--Manisha HSBC R6: IUT#207 : End
			BEGIN
				SELECT SwitchLag, PSLagOption, CalendarBasis
					INTO tSwitchLag, tPSLagOption, tCalendarBasis
				FROM PseudoSwitchLagDetTbl_Custom a
				WHERE FromFundFamilyOrFund = tFromLegalEntity
				AND ToFundFamilyOrFund = tToLegalEntity
				And a.AMCID = (Select AMCID From FundDemographicsTbl Where FundID = ipFromFund And LatestRule <> 0)
				And a.FundOrFundFamily = 'G'
				;
			EXCEPTION
				WHEN NO_DATA_FOUND THEN
				tPSLagOption := 'N';
			END;
		End If;
	
		opLag := NVL(tSwitchLag, 0);
		opFlag          := tPSLagOption;
		opCalendarBasis := tCalendarBasis;
		opDateDerivationBasic := 'S'; --NOT REQUIRED AS WE REQUIRE ONLY THE LAG AND LAG OPTION.
		
	End If;
	
EXCEPTION
	WHEN OTHERS THEN
		Dbg('Whem Others of spGetPseudoSwitchLag_h_Custom ' || DBMS_UTILITY.format_error_backtrace);
		opLag           := 0;
		opFlag          := 'N';
		opCalendarBasis := NULL;
		opDateDerivationBasic := Null;
END spGetPseudoSwitchLag_h_Custom;
/
