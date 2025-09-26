CREATE OR REPLACE PROCEDURE sppopulate_dealgprice_h_custom(p_fundid varchar2,
                                                           p_ruleeffectivedate date,
														   p_Action_Code varchar2)
Is	
/*-----------------------------------------------------------------------------------------------------
**
** File Name  : sppopulate_dealgprice_h_custom.prc
**
** Module     : Unit Trust
** 
** This source is part of the Oracle FLEXCUBE Software Product.
** Copyright (R) 2008,2021 , Oracle and/or its affiliates.  All rights reserved
** 
** 
** No part of this work may be reproduced, stored in a retrieval system, adopted 
** or transmitted in any form or by any means, electronic, mechanical, 
** photographic, graphic, optic recording or otherwise, translated in any 
** language or computer language, without the prior written permission of 
** Oracle and/or its affiliates. 
** 
** Oracle Financial Services Software Limited.
** Oracle Park, Off Western Express Highway,
** Goregaon (East), 
** Mumbai - 400 063, India
** India
-----------------------------------------------------------------------------------------------------------
CHANGE HISTORY

SFR Number         :  
Created By         :  Sujith M G.
Date 			   :  30-Nov-2021.
Change Description :  
------------------------------------------------------------------------------------------------------------
*/									   
	prev_ruleeffectivedate 	FUNDDEMOGRAPHICSHISTTBL.RULEEFFECTIVEDATE%Type;
	l_year 					NUMBER;
	p_Err_Num 				NUMBER;
	p_Err_Code  			VARCHAR2(100);
	p_Err_Params 			VARCHAR2(1000);
	---
	--Cursor to pick Non Dealing HDR Data
    Cursor CUR_NONDEALINGHDR(cpFundID FundNonDealPriceHdrTbl_Custom.FundID%TYPE, 
	                         cpRuleEffectiveDate FundNonDealPriceHdrTbl_Custom.RuleEffectiveDate%TYPE, 
							 cpYear FundNonDealPriceHdrTbl_Custom.Year%TYPE) 
	Is
		Select * from FUNDNONDEALPRICEHDRTBL_CUSTOM
		where Fundid = cpFundID
		And RuleEffectiveDate = cpRuleEffectiveDate
		And Year = cpYear;
	---
	--Cursor to pick price dates --populate Detausk Table...
	Cursor CUR_NONDEALINGDTL(cpFundID FundNonDealPriceHdrTbl_Custom.FundID%TYPE, 
	                          cpRuleEffectiveDate FundNonDealPriceHdrTbl_Custom.RuleEffectiveDate%TYPE, 
							  cpYear FundNonDealPriceHdrTbl_Custom.Year%TYPE) 
	Is
		Select * from FUNDNONDEALPRICEDETTBL_CUSTOM
		where Fundid = cpFundID
		And RuleEffectiveDate = cpRuleEffectiveDate
		And Year = cpYear;
	---
	PROCEDURE Dbg(p_msg VARCHAR2)  IS
		l_Msg     VARCHAR2(32767);
	BEGIN
		IF debug.pkg_debug_on <> 2 THEN
		   l_Msg := 'SPPOPULATE_DEALGPRICE_H_CUSTOM ==>'||p_Msg;
		   Debug.Pr_Debug('UT' ,l_Msg);
		END IF;
	END Dbg;
	---
BEGIN
	Dbg('In SPPOPULATE_DEALGPRICE_H_CUSTOM capture new record for new RuleeffectiveDate..');
	Dbg('p_Action_Code=> '|| p_Action_Code);
	Dbg('FundID=> '|| p_fundid);
	Dbg('RuleEffectiveDate=> '|| p_ruleeffectivedate);	
	Dbg('PkgGlobal.ModuleId=> '|| PkgGlobal.ModuleId);
	SELECT EXTRACT(year from p_ruleeffectivedate) INTO l_year From DUAL;
	Dbg('Year=> '||l_year);
    IF p_Action_Code = 'AUTH' THEN	
		Begin			
			Select max(ruleeffectivedate) Into prev_ruleeffectivedate
			From FUNDNONDEALPRICEHDRTBL_CUSTOM a
			WHERE a.FundID = p_fundid
			--AND a.RuleEffectiveDate = p_ruleeffectivedate
			And a.year = l_year
			AND a.record_stat='O';	 
			Dbg('Previous ruleeffectivedate => '||prev_ruleeffectivedate);
			IF  p_ruleeffectivedate > prev_ruleeffectivedate THEN
				---
				For eachrule_hdr in CUR_NONDEALINGHDR(p_fundid,prev_ruleeffectivedate,l_year)
				LOOP
					Dbg('Inserting the Records into the FUNDNONDEALPRICEHDRTBL_CUSTOM Table' );
					INSERT INTO FUNDNONDEALPRICEHDRTBL_CUSTOM VALUES (p_fundid,
																	p_ruleeffectivedate,
																	l_year,
																	'A',
																	'SYSTEM',       
																	CURRENT_TIMESTAMP,  
																	'SYSTEM',      
																	CURRENT_TIMESTAMP,
																	'Y',       
																	eachrule_hdr.mod_no+1,         
																	'O');
				End Loop;
				---
				For eachrule_dtl in CUR_NONDEALINGDTL(p_fundid,prev_ruleeffectivedate,l_year)
				LOOP
					Dbg('Inserting the Records into the FUNDNONDEALPRICEDETTBL_CUSTOM Table with pricedate '||eachrule_dtl.pricedate );
					INSERT INTO FUNDNONDEALPRICEDETTBL_CUSTOM VALUES (p_fundid,
																	p_ruleeffectivedate,
																	l_year,
																	eachrule_dtl.pricedate,
																	eachrule_dtl.subnondealing,
																	eachrule_dtl.rednondealing);
				End Loop;	
				---
			End If;		
		End;  
    End IF;		
	Dbg('Returning Success From SPPOPULATE_DEALGPRICE_H_CUSTOM..');	
EXCEPTION
	WHEN OTHERS THEN		
		Debug.Pr_Debug('**','In When others of sppopulate_dealgprice_h_custom ..');
		Debug.Pr_Debug('**',SQLERRM);
		p_Err_Code    := 'ST-OTHR-001';
		p_Err_Params  := NULL;			
END sppopulate_dealgprice_h_custom;
/