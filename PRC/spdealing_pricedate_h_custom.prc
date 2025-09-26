CREATE OR REPLACE PROCEDURE spdealing_pricedate_h_custom(iptxndate 				IN  sysparamtbl.datetoday%type
														,ipfundid           	IN  funddemographicstbl.fundid%type
														,ipruleeffectivedate	IN  funddemographicstbl.ruleeffectivedate%type
														,iptransactiontype  	IN  specificfundpricedatesetuptbl.transactiontype%type
														,ippricedate        	IN  consolidatedtxntbl.frompricedate%type
														,operrorcode        	OUT spresulttbl.errorcode%type
														,operrormsg         	OUT spresulttbl.description%type
														,operrornumber      	OUT spresulttbl.errornumber%type
														,operrorproc        	OUT spresulttbl.procedurename%type
														,oppricedate        	OUT sysparamtbl.datetoday%type
														,opvalidprice       	OUT varchar2)														
As
/*-----------------------------------------------------------------------------------------------------
**
** File Name  : spdealing_pricedate_h_custom.prc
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
Change Description :  New procedure for Non Dealing Price Txn Processing.
                      If a particular price date is marked for non-dealing for a transaction type, same will not be picked by transaction for price date.
					  
					  If Subscription price is called out for non-dealing price, same price will not be used for Subscription and Pseudo Switch-in Subscription transactions.  
					  
					  If Redemption price is called out for non-dealing, same price will not be used for Redemption and Pseudo Switch-out Redemption transactions.  

------------------------------------------------------------------------------------------------------------
*/
--local variables..
l_txndate 			sysparamtbl.datetoday%type;
l_previous_pricedt	sysparamtbl.datetoday%type;
l_validprice 		varchar2(1);
p_err_num 			number;
p_procname 			varchar2(100);
l_pricedate 		sysparamtbl.datetoday%type;
l_count				number;
l_year				varchar2(4);
tRuleEffectiveDate	fundnondealpricehdrtbl_custom.Ruleeffectivedate%type;	--Joseph@HSBCPROD/HSSIS-28770::04-Apr-2023

---debug proc..
PROCEDURE DBG(P_MSG VARCHAR2)  IS
L_MSG     VARCHAR2(32767);
BEGIN
L_MSG := 'spdealing_pricedate_h_custom ==> '||P_MSG;
DEBUG.PR_DEBUG('CV' ,L_MSG);
END DBG;

PROCEDURE Pr_Log_Error(p_Function_Id in VARCHAR2,p_Source VARCHAR2,p_Err_Code VARCHAR2, p_Err_Params VARCHAR2) IS
BEGIN
	Cspks_Req_Utils.Pr_Log_Error(p_Source,p_Function_Id,p_Err_Code,p_Err_Params);
END Pr_Log_Error;	
	---start the code..
begin
	---all parameters printed inside the proc...
	Dbg('Here Starts the SPDEALING_PRICEDATE_H_CUSTOM.....');
	Dbg('txn~fundid => '||ipfundid);
	Dbg('txn~ruleeffectivedate => '||ipruleeffectivedate);
	Dbg('txn~pricedate => '||ippricedate);
	Dbg('txn~transactionndate => '||iptxndate);
	Dbg('txn~transactiontype => '||iptransactiontype);
	Dbg('txn~derived pricedate => '||ippricedate);
	Dbg('txn~oppricedate => '||oppricedate);
	l_previous_pricedt	:= ippricedate;
	l_year := to_char(to_date(ippricedate),'YYYY');
	Dbg('txn~l_previous_pricedt => '||l_previous_pricedt);
	Dbg('txn~l_year => '||l_year);
	
	--Joseph@HSBCPROD/HSSIS-28770::04-Apr-2023 start
	--Here ipruleeffectivedate incoming is latest Fund RuleEffectiveDate.	
	--When user amends Fund Rule, RuleEffective date can change at UTDFNDRL level. Not necessarily will the user recreate/amend UTDFNDPM maintenance to match the RuleEffectiveDate at UTDFNDPM level.
	--This will mean that RuleEffectiveDate at UTDFNDPM and UTDFNDRL level will not always match and hence below will not fetch any records.
	--Hence, lets take the latest Non-dealing-pricedates available and not compare UTDFNDRL Rule Effective date with UTDFNDPM Rule Effective date.
	Dbg('PkgGlobal.Appdate=>'||PkgGlobal.Appdate);
	BEGIN
		SELECT MAX(RuleEffectiveDate)
		INTO tRuleEffectiveDate
		FROM fundnondealpricehdrtbl_custom
		WHERE FundID = ipfundid
		AND RuleEffectiveDate <= PkgGlobal.Appdate;
	EXCEPTION
		WHEN OTHERS THEN
			Dbg(SQLERRM);
			tRuleEffectiveDate := ipruleeffectivedate;
	END;
	Dbg('tRuleEffectiveDate=>'||tRuleEffectiveDate);		
	--Joseph@HSBCPROD/HSSIS-28770::04-Apr-2023 end
	
	---check the price date derived is marked for non-dealing
	IF iptransactiontype in('02') Then	
		Dbg('Check Non dealing maintained for Fund and Pricedate');
		select count(*) into l_count 
		From fundnondealpricehdrtbl_custom a,
			 fundnondealpricedettbl_custom b		     
		where a.fundid = b.fundid
		and a.ruleeffectivedate = b.ruleeffectivedate
		and a.year = b.year
		and a.fundid = ipfundid
		--Joseph@HSBCPROD/HSSIS-28770::04-Apr-2023 start
		--and a.ruleeffectivedate = ipruleeffectivedate
		and a.ruleeffectivedate = tRuleEffectiveDate
		--Joseph@HSBCPROD/HSSIS-28770::04-Apr-2023 end
		and b.pricedate = ippricedate
		--Joseph@HSBCMINT/GLOBALTA-20645 Changes 10-Jan-2023 START
		--No need to check the YEAR when we are comparing the pricedate anyway
		--and a.year = l_year	
		--Joseph@HSBCMINT/GLOBALTA-20645 Changes 10-Jan-2023 END		
		And a.auth_stat ='A'
		And a.record_stat='O'
		and subnondealing <> 0;		
		------
		Dbg('Check ~~ Over Non dealing maintained for Fund and Pricedate count is '||l_count);
		IF l_count > 0 Then
			Dbg('non dealing maintenance present for the fund '|| ipfundid|| ' and price date '||ippricedate ||' So Picking next available date without Non Dealing');
			begin			
				--Joseph@HSBCMINT/GLOBALTA-21480 Changes 07-Feb-2023 START
				--select pricedate into oppricedate 
				select MIN(pricedate) into oppricedate 
				--Joseph@HSBCMINT/GLOBALTA-21480 Changes 07-Feb-2023 END
				from fundnondealpricedettbl_custom 
				where fundid = ipfundid
				--Joseph@HSBCPROD/HSSIS-28770::04-Apr-2023 start
				--and ruleeffectivedate = ipruleeffectivedate
				and ruleeffectivedate = tRuleEffectiveDate
				--Joseph@HSBCPROD/HSSIS-28770::04-Apr-2023 end
				and pricedate > ippricedate
				--Joseph@HSBCMINT/GLOBALTA-20645 Changes 10-Jan-2023 START
				--If any pricedate falls in December and there are no dealing dates left for Fund for December then system will not proceed to check for January the corresponding year and throw E-INVALID error.
				--and year = to_char(to_date(ippricedate),'YYYY')
				--Joseph@HSBCMINT/GLOBALTA-20645 Changes 10-Jan-2023 END
				and SubNonDealing = 0
				--Joseph@HSBCMINT/GLOBALTA-18796 Changes 24-Nov-2022 START
				--Also we should check that the pricedate should not be an EmergencyHoliday 
				--and rownum <=1
				and Not Exists (Select 1 From EMERGENCYHOLIDAYENTITYTBL b Where b.emergencydate = pricedate And b.fundid = fundid)
				--and rownum < 2 --Joseph@HSBCMINT/GLOBALTA-21480 Changes 07-Feb-2023 --commented this out and using Min function above instead
				--Joseph@HSBCMINT/GLOBALTA-18796 Changes 24-Nov-2022 END				
				order by pricedate;
				Dbg('non dealing maintenance present for the fund and price date!.....after repopulate the price date');
			Exception 
			When NO_DATA_FOUND Then
				Dbg('all price dates marked as non dealing for the fund ~ '||ipfundid);	
				select max(pricedate) into l_txndate  
				from fundnondealpricedettbl_custom 
				where fundid = ipfundid
				--Joseph@HSBCPROD/HSSIS-28770::04-Apr-2023 start
				--and ruleeffectivedate = ipruleeffectivedate
				and ruleeffectivedate = tRuleEffectiveDate
				--Joseph@HSBCPROD/HSSIS-28770::04-Apr-2023 end
				and year = to_char(to_date(ippricedate),'YYYY');				
				Dbg('no date found for the fund in fundnondealpricedettbl_custom table. so deriving price date again');	
				Dbg('calling spcmngetpricedates for price derivation with l_txndate as '||l_txndate);
				Dbg('calling spcmngetpricedates for price derivation with pkgglobal.moduleid as '||pkgglobal.moduleid);					
				pr_log_error(Null,'UTDFNDPM','E-INVALID','@pricedate Calendar not maintained beyond the current Year');
			When Others
			Then
				Dbg(substr(sqlerrm,1,100));
				operrorcode     := 'E-SQLERR';
				operrormsg      := 'General Exception occured in spdealing_pricedate_h_custom ' || substr(sqlerrm,1,100);
				operrornumber   := '20058';
				operrorproc     := 'spdealing_pricedate_h_custom';    
			End;
		End if;		
	ElsIF iptransactiontype in('03') Then	
		Dbg('Check Non dealing maintained for Fund and Pricedate');
		select count(*) into l_count 
		From fundnondealpricehdrtbl_custom a,
			 fundnondealpricedettbl_custom b		     
		where a.fundid = b.fundid
		and a.ruleeffectivedate = b.ruleeffectivedate
		and a.year = b.year
		and a.fundid = ipfundid
		--Joseph@HSBCPROD/HSSIS-28770::04-Apr-2023 start
		--and a.ruleeffectivedate = ipruleeffectivedate
		and a.ruleeffectivedate = tRuleEffectiveDate
		--Joseph@HSBCPROD/HSSIS-28770::04-Apr-2023 end
		and b.pricedate = ippricedate	
		--Joseph@HSBCMINT/GLOBALTA-20645 Changes 10-Jan-2023 START
		--No need to check the YEAR when we are comparing the pricedate anyway
		--and a.year = l_year	
		--Joseph@HSBCMINT/GLOBALTA-20645 Changes 10-Jan-2023 END		
		And a.auth_stat ='A'
		And a.record_stat='O'
		and RedNonDealing <> 0;
		------
		IF l_count > 0 Then
			Dbg('non dealing maintenance present for the fund '|| ipfundid|| ' and price date '||ippricedate ||' So Picking next available date without Non Dealing');
			begin
				--Joseph@HSBCMINT/GLOBALTA-21480 Changes 07-Feb-2023 START
				--select pricedate into oppricedate 
				select MIN(pricedate) into oppricedate 
				--Joseph@HSBCMINT/GLOBALTA-21480 Changes 07-Feb-2023 END
				from fundnondealpricedettbl_custom 
				where fundid = ipfundid
				--Joseph@HSBCPROD/HSSIS-28770::04-Apr-2023 start
				--and ruleeffectivedate = ipruleeffectivedate
				and ruleeffectivedate = tRuleEffectiveDate
				--Joseph@HSBCPROD/HSSIS-28770::04-Apr-2023 end
				and pricedate > ippricedate
				and RedNonDealing = 0
				--Joseph@HSBCMINT/GLOBALTA-20645 Changes 10-Jan-2023 START
				--If any pricedate falls in December and there are no dealing dates left for Fund for December then system will not proceed to check for January the corresponding year and throw E-INVALID error.
				--and year = to_char(to_date(ippricedate),'YYYY')
				--Joseph@HSBCMINT/GLOBALTA-20645 Changes 10-Jan-2023 END
				--Joseph@HSBCMINT/GLOBALTA-18796 Changes 24-Nov-2022 START
				--Also we should check that the pricedate should not be an EmergencyHoliday 
				--and rownum <=1
				and Not Exists (Select 1 From EMERGENCYHOLIDAYENTITYTBL b Where b.emergencydate = pricedate And b.fundid = fundid)
				--and rownum < 2 --Joseph@HSBCMINT/GLOBALTA-21480 Changes 07-Feb-2023 --commented this out and using Min function above instead
				--Joseph@HSBCMINT/GLOBALTA-18796 Changes 24-Nov-2022 END
				order by pricedate;
				Dbg('Non Dealing Maintenance present for the fund and price date!.....after repopulate the price date  '||oppricedate);
			Exception 
			When NO_DATA_FOUND Then
				Dbg('All price dates marked as non dealing for the fund ~ '||ipfundid);	
				select max(pricedate) into l_txndate  
				from fundnondealpricedettbl_custom 
				where fundid = ipfundid
				--Joseph@HSBCPROD/HSSIS-28770::04-Apr-2023 start
				--and ruleeffectivedate = ipruleeffectivedate
				and ruleeffectivedate = tRuleEffectiveDate
				--Joseph@HSBCPROD/HSSIS-28770::04-Apr-2023 end
				and year = to_char(to_date(ippricedate),'YYYY');				
				Dbg('no date found for the fund in fundnondealpricedettbl_custom table. so deriving price date again');	
				Dbg('calling spcmngetpricedates for price derivation with l_txndate as '||l_txndate);
				Dbg('calling spcmngetpricedates for price derivation with pkgglobal.moduleid as '||pkgglobal.moduleid);	
				pr_log_error(Null,'UTDFNDPM','E-INVALID','@pricedate Calendar not maintained beyond the current Year');
			When Others
			Then
				Dbg(substr(sqlerrm,1,100));
				operrorcode     := 'E-SQLERR';
				operrormsg      := 'General Exception occured in spdealing_pricedate_h_custom ' || substr(sqlerrm,1,100);
				operrornumber   := '20058';
				operrorproc     := 'spdealing_pricedate_h_custom';    
			End;
		End if;	
	End if;
	Dbg('After txn~oppricedate => '||oppricedate);
	IF oppricedate Is Null THEN
		oppricedate := ippricedate;
	End If ;
	operrorcode     := 'I-SUCCESS';
    operrormsg      := 'Activity completed successfully';
    operrornumber   := 20056;
    operrorproc     := 'spdealing_pricedate_h_custom';
	Dbg('Sucessfully completed dealing price derivation from spdealing_pricedate_h_custom: '||oppricedate);
Exception 
When Others
Then
	Dbg(substr(sqlerrm,1,100));
    operrorcode     := 'E-SQLERR';
    operrormsg      := 'General Exception occured in spdealing_pricedate_h_custom ' || substr(sqlerrm,1,100);
    operrornumber   := '20058';
    operrorproc     := 'spdealing_pricedate_h_custom';    
End spdealing_pricedate_h_custom;
/