 
CREATE OR REPLACE PROCEDURE SpSetLatestRuleforMMAst_Custom
(ipKeyString	     	SpResultTbl.Keystring%Type
--Sankha@GSUPP FCIS 6.5 PROD/LIVE00566035 Changes on 15-Feb-2015 START
--,ipModuleID 		VARCHAR2)
,ipModuleID VARCHAR2
,ipApplicableLevel VARCHAR2 := 'ALL'
,ipFundFamilyOrFundID VARCHAR2 := 'ALL')
--Sankha@GSUPP FCIS 6.5 PROD/LIVE00566035 Changes on 15-Feb-2015 END
IS
/**********************************************************************************
Author  	: Sushree Dash
Date   		: 21/09/2012
Purpose     : Set Latest rule for Multi Manager Asset Allocation

This source is part of the Oracle FLEXCUBE Investor Services Software System and is
copyrighted by Oracle Financial Services Software Limited.

All rights reserved.
No part of this work may be reproduced, stored in a retrieval system,
adopted or transmitted in any form or by any means, electronic, mechanical,
photographic, graphic, optic recording or otherwise, translated in any language
or computer language, without the prior written permission of
Oracle Financial Services Software Limited.

Oracle Financial Services Software Limited.
10-11, SDF I, SEEPZ, Andheri (East),
MUMBAI - 400 096.
INDIA

Copyright © 2015 by Oracle Financial Services Software Limited.
**  Last Modified By    :   JASPREET SINGH
**  Last modified on    :   09/03/2016
**  Reason              :   HSBC Upgrade
****************************************************************************/
tDateToday	SysParamTbl.DateToday%Type;
SetLatestFail	Exception;

Cursor MultiMgrCursor
IS
--Sankha@GSUPP FCIS 6.5 PROD/LIVE00566035 Changes on 15-Feb-2015 START
/*
-- Praveen HSBC UAT/4040 - Start
-- Select SETUPREFNO, APPLICABLELEVEL, FUNDID, FUNDFAMILYID, DISABLED ,EFFECTIVEDATE
Select DISTINCT SETUPREFNO, APPLICABLELEVEL, FUNDID, FUNDFAMILYID, DISABLED ,EFFECTIVEDATE, Mod_No
-- Praveen HSBC UAT/4040 - End 
FROM Multimgrassetalcdettbl_Custom a
WHERE EFFECTIVEDATE = (Select MAX(EffectiveDate)
			From Multimgrassetalcdettbl_Custom b
			Where a.APPLICABLELEVEL = b.APPLICABLELEVEL
			And NVL(a.FundID,'~') = NVL(b.FundID,'~')
			And NVL(a.FundFamilyID,'~') = NVL(b.FundFamilyID,'~')
			-- Praveen HSBC UAT/4175 - Start
			-- And b.Disabled = 'N'
			-- Praveen HSBC UAT/4175 - End
			AND Auth_Stat = 'A' 
			And EffectiveDate <= tDateToday)
-- Praveen HSBC UAT/4040 - Start
-- AND Auth_Stat = 'A';
AND Auth_Stat = 'A'  AND Nvl(LatestRule, 'N') = 'N'
AND NOT EXISTS (
			SELECT 1 FROM Multimgrassetalcdettbl_Custom C WHERE 
			NVL(a.FundID, '~') = NVL(C.FundID, '~') And
			NVL(a.FundFamilyID, '~') = NVL(C.FundFamilyID, '~') And 
			a.APPLICABLELEVEL = C.APPLICABLELEVEL And 
			Nvl(c.LatestRule, 'N') = 'Y' AND 
			a.Mod_No < c.Mod_No 
		)
-- Praveen HSBC UAT/4175 - Start
-- AND A.Disabled = 'N' 
ORDER BY EFFECTIVEDATE, Mod_No;
-- Praveen HSBC UAT/4175 - Start
-- Praveen HSBC UAT/4040 - End
*/
SELECT DISTINCT a.applicablelevel, a.fundid, a.fundfamilyid
FROM MultiMgrAssetAlcHdrTbl_Custom a
WHERE a.Auth_Stat = 'A'
AND (
	(ipApplicableLevel = 'ALL' AND ipFundFamilyOrFundID = 'ALL')
	OR
	(ipApplicableLevel = 'ALL' AND ipFundFamilyOrFundID <> 'ALL' AND (ipFundFamilyOrFundID = a.fundid OR ipFundFamilyOrFundID = a.fundfamilyid))
	OR
	(ipApplicableLevel = 'F' AND ipFundFamilyOrFundID = 'ALL' AND a.applicablelevel = 'F')
	OR
	(ipApplicableLevel = 'F' AND ipFundFamilyOrFundID <> 'ALL' AND a.applicablelevel = 'F' AND a.fundid = ipFundFamilyOrFundID)
	OR
	(ipApplicableLevel = 'M' AND ipFundFamilyOrFundID = 'ALL' AND a.applicablelevel = 'M')
	OR
	(ipApplicableLevel = 'M' AND ipFundFamilyOrFundID <> 'ALL' AND a.applicablelevel = 'M' AND a.fundfamilyid = ipFundFamilyOrFundID)
	);
--Sankha@GSUPP FCIS 6.5 PROD/LIVE00566035 Changes on 15-Feb-2015 END

BEGIN
	SavePoint SetLatest;
	Select DateToday Into tDatetoday From SysParamTbl;

	For Eachrec in MultiMgrCursor Loop
	BEGIN
		
		Update MultiMgrAssetAlcHdrTbl_Custom
		Set LatestRule = 'N'
		Where APPLICABLELEVEL = EachRec.APPLICABLELEVEL
		And NVL(FundID,'~') = NVL(Eachrec.FundID,'~')
		And NVL(FundFamilyID,'~') = NVL(Eachrec.FundFamilyID,'~');

		--Sankha@GSUPP FCIS 6.5 PROD/LIVE00566035 Changes on 15-Feb-2015 START
		/*
		Update Multimgrassetalcdettbl_Custom
		Set LatestRule = 'Y'
		Where SetupRefNo =  Eachrec.SetupRefNo 
		And APPLICABLELEVEL = EachRec.APPLICABLELEVEL
		And NVL(FundID,'~') = NVL(Eachrec.FundID,'~')
		And NVL(FundFamilyID,'~') = NVL(Eachrec.FundFamilyID,'~')
		And EffectiveDate = Eachrec.EffectiveDate
		And Auth_Stat = 'A'
		-- Praveen HSBC UAT/4040 - Start
		And Mod_No = Eachrec.Mod_No
		;
		-- Praveen HSBC UAT/4040 - End
		*/
		UPDATE MultiMgrAssetAlcHdrTbl_Custom a
		SET a.latestrule = 'Y'
		WHERE a.applicablelevel = EachRec.applicablelevel
		AND NVL(a.fundid, '~') = NVL(EachRec.fundid, '~')
		AND NVL(a.fundfamilyid, '~') = NVL(EachRec.fundfamilyid, '~')
		AND a.Auth_Stat = 'A'
		AND a.effectivedate = (SELECT MAX(b.effectivedate)
			FROM MultiMgrAssetAlcHdrTbl_Custom b
			WHERE b.applicablelevel = a.applicablelevel
			AND NVL(b.fundid, '~') = NVL(a.fundid, '~')
			AND NVL(b.fundfamilyid, '~') = NVL(a.fundfamilyid, '~')
			AND b.Auth_Stat = a.Auth_Stat
			AND b.effectivedate <= tDateToday)
		AND a.Mod_No = (SELECT MAX(c.Mod_No)
			FROM MultiMgrAssetAlcHdrTbl_Custom c
			WHERE c.applicablelevel = a.applicablelevel
			AND NVL(c.fundid, '~') = NVL(a.fundid, '~')
			AND NVL(c.fundfamilyid, '~') = NVL(a.fundfamilyid, '~')
			AND c.Auth_Stat = a.Auth_Stat
			AND c.effectivedate = a.effectivedate);
			--Sankha@GSUPP FCIS 6.5 PROD/LIVE00566035 Changes on 15-Feb-2015 END
		
	EXCEPTION
		WHEN OTHERS THEN
			Raise SetLatestFail;
	END;	
		
	END LOOP;
EXCEPTION
	WHEN SetLatestFail THEN
		ROLLBACK To SetLatest;
		SpInsertResultTbl('I-FAIL','', '',' ',ipKeyString,20037);
	WHEN OTHERS THEN
		ROLLBACK To SetLatest;
		SpInsertResultTbl('I-FAIL','', '',' ',ipKeyString,20037);
	
END SpSetLatestRuleforMMAst_Custom;
/