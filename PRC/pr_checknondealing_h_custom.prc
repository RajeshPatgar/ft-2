CREATE OR REPLACE PROCEDURE pr_checknondealing_h_custom(ipfundid funddemographicstbl.fundid%type,
														ippricedate consolidatedtxntbl.FromPriceDate%type)

As
/*-----------------------------------------------------------------------------------------------------
**
** File Name  : pr_checknondealing_h_custom.prc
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
Date 			   :  20-DEC-2021.
Change Description :  
------------------------------------------------------------------------------------------------------------
*/
	---
	l_count number;
	PROCEDURE Pr_Log_Error(p_Function_Id in VARCHAR2,p_Source VARCHAR2,p_Err_Code VARCHAR2, p_Err_Params VARCHAR2)
	IS
	BEGIN
		Cspks_Req_Utils.Pr_Log_Error(p_Source,p_Function_Id,p_Err_Code,p_Err_Params);
	END Pr_Log_Error;
	--- 
	PROCEDURE DBG(P_MSG VARCHAR2)  IS
	L_MSG     VARCHAR2(32767);
	BEGIN
	L_MSG := 'pr_checknondealing ==> '||P_MSG;
	DEBUG.PR_DEBUG('CV' ,L_MSG);
	END DBG;
	---
Begin
	Dbg('Satrt of pr_checknondealing ....');
    If pkgtransactionbll.pkgtxn.v_consolidatedtxntbl.transactiontype = '02' Then
		Dbg('The transaction is subscription and checking specific parmaeters for that..');
		Select count(*) into l_count 
		From fundnondealpricehdrtbl_custom a,
			 fundnondealpricedettbl_custom b		     
		where a.fundid = b.fundid
		and a.ruleeffectivedate = b.ruleeffectivedate
		and a.year = b.year
		and a.fundid = ipfundid
		and a.ruleeffectivedate = (Select Max(ruleeffectivedate) 
						--FCIS_14.5.0.0.0$HSBCMINT :: PROD :: HSSIS-28680 :: Sathiss :: 25-Apr-2023 :: Starts
						-- From fundnondealpricehdrtbl_custom
						FROM FundNonDealPriceHDRTbl_Custom a
						--FCIS_14.5.0.0.0$HSBCMINT :: PROD :: HSSIS-28680 :: Sathiss :: 25-Apr-2023 :: Ends
						where fundid = ipfundid
						and a.year = to_char(to_date(ippricedate),'YYYY')		
						And a.auth_stat = 'A'
						And a.record_stat = 'O')
		and b.pricedate = ippricedate
		and a.year = to_char(to_date(ippricedate),'YYYY')		
		And a.auth_stat ='A'
		And a.record_stat = 'O'
		and subnondealing <> 0;
		Dbg('After check for Subscription transaction. The count is ~: '||l_count);
    Elsif pkgtransactionbll.pkgtxn.v_consolidatedtxntbl.transactiontype = '03' Then
		Dbg('The transaction is redemption and checking specific parmaeters for that..');
		Select count(*) into l_count 
		From fundnondealpricehdrtbl_custom a,
			 fundnondealpricedettbl_custom b		     
		where a.fundid = b.fundid
		and a.ruleeffectivedate = b.ruleeffectivedate
		and a.year = b.year
		and a.fundid = ipfundid
		and a.ruleeffectivedate = (Select Max(ruleeffectivedate) 
						--FCIS_14.5.0.0.0$HSBCMINT :: PROD :: HSSIS-28680 :: Sathiss :: 25-Apr-2023 :: Starts
						-- From fundnondealpricehdrtbl_custom
						FROM FundNonDealPriceHDRTbl_Custom a
						--FCIS_14.5.0.0.0$HSBCMINT :: PROD :: HSSIS-28680 :: Sathiss :: 25-Apr-2023 :: Ends
						where fundid = ipfundid
						and a.year = to_char(to_date(ippricedate),'YYYY')		
						And a.auth_stat = 'A'
						And a.record_stat = 'O')
		and b.pricedate = ippricedate
		and a.year = to_char(to_date(ippricedate),'YYYY')		
		And a.auth_stat ='A'
		And a.record_stat = 'O'
		and rednondealing <> 0;
		Dbg('After check for redemption transaction. The count is ~: '||l_count);
    End if;
	Dbg('Sucessfully came out of pr_checknondealing checking the count');
    If l_count > 0 Then
      Dbg('Came here ~~~ with pricedate...'||pkgtransactionbll.pkgtxn.v_consolidatedtxntbl.FromPriceDate);
      Pr_Log_Error(NULL, NULL,'E-NONDEALINGPRICE',pkgtransactionbll.pkgtxn.v_consolidatedtxntbl.FromPriceDate);
      return;
    End If;
	Dbg('Sucessfully came out of pr_checknondealing');
Exception 
When Others THEN
	Dbg('Sql Error ~~ '||substr(sqlerrm,1,200));
	return;
END pr_checknondealing_h_custom;
/