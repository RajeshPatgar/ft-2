CREATE OR REPLACE PROCEDURE spgetnsccsdd_custom_wrapper(ipFundID            	IN UnitHolderFundTbl.FundID%TYPE,
														ipFBCHolApp				IN Txnprocessingrulestbl_Custom.Fbccalendarapp%type,
														ipFundbaseccy			IN Funddemographicstbl.Fundbasecurrency%type,
														ipTransactionDate   	IN ConsolidatedTxnTbl.TransactionDate%TYPE,
														ipTransactionType   	IN ConsolidatedTxnTbl.TransactionType%TYPE,
														ipTransactionCurrency	IN ConsolidatedTxnTbl.TransactionCurrency%TYPE,
														ipModuleID          	IN VARCHAR2,
														ipRefType        		IN ConsolidatedTxnTbl.RefType%TYPE,
														opSettlementDate    	IN DATE,
														tPlatformValue			IN VARCHAR2,
														iptbccalendarapp		IN VARCHAR2,
														opErrorCode         	OUT spResultTbl.ErrorCode%TYPE,
														opErrorNumber       	OUT spResultTbl.ErrorNumber%TYPE,
														opErrorMessage      	OUT spResultTbl.Description%TYPE,
														l_count					OUT number)
As
/*-----------------------------------------------------------------------------------------------------
**
** File Name  : spgetnsccsdd_custom_wrapper.prc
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
SFR Number         :  FCIS_14.5.0.0.0$HSBC :: MINT – NSCC Transaction Settlement Date Changes :: NSCC Generic Changes
Created By         :  Vipul Sinha.
Date 			   :  02-Jul_2022.
Change Description :  New procedure for Derive SettlementDate considering the NSCC Holidays.                      

------------------------------------------------------------------------------------------------------------
*/
--Local Variables..
l_txnDate 					consolidatedtxntbl.transactiondate%type;
l_DealDt					consolidatedtxntbl.dealingdate%type;
l_priceDt					consolidatedtxntbl.topricedate%type;
l_isHoliday					Boolean;
tPayLagCurr 				TxnProcessingRulesTbl_Custom.PayLagCurrency%TYPE := NULL;
l_setlcheckstartdate 		consolidatedtxntbl.settlementdate%type;
tSettlementDate				consolidatedtxntbl.settlementdate%type;
tSettelmentMethod 			txnprocessingrulestbl_custom.SettlementMethod%type;
l_StartDateCheck	 		consolidatedtxntbl.settlementdate%type;	
l_EndSddDateCheck			consolidatedtxntbl.settlementdate%type;	
optempsdd					consolidatedtxntbl.transactiondate%type := Null;
---Debug Proc..
PROCEDURE DBG(P_MSG VARCHAR2)  IS
	L_MSG     VARCHAR2(32767);
BEGIN
	L_MSG := 'spgetnsccsdd_custom_wrapper ==> '||P_MSG;
	DEBUG.PR_DEBUG('CV' ,L_MSG);
END DBG;
----Log Error...
PROCEDURE Pr_Log_Error(p_Function_Id in VARCHAR2,
					   p_Source VARCHAR2,
					   p_Err_Code VARCHAR2, 
					   p_Err_Params VARCHAR2) IS
BEGIN
	Cspks_Req_Utils.Pr_Log_Error(p_Source,
								 p_Function_Id,
								 p_Err_Code,
								 p_Err_Params);
END Pr_Log_Error;

FUNCTION getOrigSettlementDate(ipstartdate 	IN Date, 
								ipFundID 	IN Varchar2,
								iptransactiontype 	IN Varchar2,
								ipModuleID 			IN Varchar2,
								opSettlementDate	IN Date,
								opSettleDate OUT DATE)
RETURN DATE IS
  WeekendBit1         		NUMBER(1) := 0;
  WeekendBit2         		NUMBER(2) := 0;
  tWeekEndBits        		HolidayTbl.WeekendBits%TYPE;
  tOrigSettlementdate 		DATE;
  tday                		NUMBER(1) := 0;
  tpaymentlagcalendarbasis 	TxnProcessingRulesTbl.paymentlagcalendarbasis%type;
  tpaymentlag				TxnProcessingRulesTbl.paymentlag%type;
  tentityid					HolidayTbl.Entityid%TYPE;
  tEntityType				HolidayTbl.EntityType%TYPE;
  tderivedsettlementdate	Date;
  
BEGIN
	Dbg('At start of get Original Settlement Date');
	BEGIN
		SELECT WeekendBits Into tWeekEndBits
		FROM HolidayTbl
		WHERE EntityType = tEntityType
		AND EntityID = tentityid
		And Once_Auth = 'Y';
	EXCEPTION
		WHEN NO_DATA_FOUND THEN
			tWeekEndBits := '1000001';
		WHEN OTHERS THEN
			tWeekEndBits := '1000001';		
	END;
	----
	WeekendBit1         := INSTR(tWeekEndBits, '1', 1, 1);
	WeekendBit2         := INSTR(tWeekEndBits, '1', 1, 2);
	IF opSettlementDate is Not Null Then
		tOrigSettlementdate := opSettlementDate -1;
		LOOP
			IF tOrigSettlementdate Is Not Null Then
				tday := TO_NUMBER(TO_CHAR(tOrigSettlementdate, 'D'));
				Dbg(' tDAY' || tday);
				IF (((WeekendBit1 > 0 AND tday <> WeekendBit1) OR (WeekendBit1 = 0)) AND ((WeekendBit2 > 0 AND tday <> WeekendBit2) OR (WeekendBit2 = 0))) THEN
					Dbg(' INSIDE EXIT ' || tOrigSettlementdate);
					EXIT;
				END IF;
				tOrigSettlementdate := tOrigSettlementdate - 1;
			End If;
		END LOOP;
	End IF;
	Dbg(' tOrigSettlementdate ' || tOrigSettlementdate);
	opSettleDate := tOrigSettlementdate;
	RETURN	opSettleDate;
EXCEPTION When Others Then
	Dbg('Error in  opSettleDate Derivation ' || sqlerrm);
	opSettleDate := Null;
	RETURN	opSettleDate;
END getOrigSettlementDate;

----pr_NSCC_Holiday_Derivation Logic Starts Here
Procedure pr_NSCC_Holiday_Derivation(ipFundID            	IN UnitHolderFundTbl.FundID%TYPE,
									ipTransactionDate   	IN ConsolidatedTxnTbl.TransactionDate%TYPE,
									ipTransactionType   	IN ConsolidatedTxnTbl.TransactionType%TYPE,
									ipTransactionCurrency	IN ConsolidatedTxnTbl.TransactionCurrency%TYPE,
									ipModuleID          	IN VARCHAR2,
									ipRefType        		IN ConsolidatedTxnTbl.RefType%TYPE,
									opSettlementDate    	IN DATE,
									tPlatformValue			IN VARCHAR2,
									iptbccalendarapp		IN VARCHAR2,
									opErrorCode         	OUT spResultTbl.ErrorCode%TYPE,
									opErrorNumber       	OUT spResultTbl.ErrorNumber%TYPE,
									opErrorMessage      	OUT spResultTbl.Description%TYPE,
									l_count					OUT number				
									) As
	l_derivedSettlementDate 	Date;
	tFundbaseccy				Funddemographicstbl.Fundbasecurrency%Type;
	Begin
		Begin
			Select paylagcurrency,NVL(settlementmethod, 'D') Into tPayLagCurr,tSettelmentMethod
			From TxnProcessingRulesTbl_Custom
			Where Fundid = ipFundID
			And transactiontype = ipTransactionType
			And Ruleeffectivedate = (SELECT MAX(ruleeffectivedate)
										FROM funddemographicstbl b
									WHERE b.fundid = ipFundID
										And b.once_auth = 'Y'
										AND b.latestrule <> 0
										AND Record_Stat = 'O');								   
		Exception 
			When Others Then
				tPayLagCurr := Null;
				tSettelmentMethod := 'D';
		End;
		----
		l_txnDate 	:= pkgTransactionbll.pkgTxn.v_consolidatedtxntbl.Transactiondate;
		l_DealDt	:= pkgTransactionbll.pkgTxn.v_consolidatedtxntbl.dealingdate; 
		l_priceDt	:= pkgTransactionbll.pkgTxn.v_consolidatedtxntbl.topricedate;
		l_count		:= 0;
		DBG('tPayLagCurr is: '||tPayLagCurr);
		DBG('tSettelmentMethod is: '||tSettelmentMethod);
		DBG('l_txnDate: '||l_txnDate || ' and l_DealDt is: '||l_DealDt||' and l_priceDt is: '||' and l_count now is: '||l_count);
		Dbg('l_DealDt at start is: '||l_DealDt);		
		--Check for taking Start date for NSCC Holiday Check..
		IF tSettelmentMethod = 'D' Then
			l_setlcheckstartdate := l_DealDt;
		ElsIf tSettelmentMethod = 'P' Then
			l_setlcheckstartdate := l_priceDt;
		ElsIf tSettelmentMethod = 'T' Then
			l_setlcheckstartdate := l_txnDate;
		Else
			l_setlcheckstartdate := l_DealDt;
		End If;
		----
		IF l_setlcheckstartdate is Null Then 
			IF pkgTransactionbll.pkgTxn.v_consolidatedtxntbl.TransactionType in('02','03') And pkgTransactionbll.pkgTxn.v_consolidatedtxntbl.reftype = 'PS' Then
				l_setlcheckstartdate := pkgTransactionbll.pkgTxn.v_consolidatedtxntbl.Transactiondate;		
			End IF;
		End IF;
		----
		IF l_setlcheckstartdate is Null Then
			Dbg('Derived the l_setlcheckstartdate is Null so returning....');
			Return;
		Else 
			Dbg('Going to derive the l_derivedSettlementDate with start date as : '||l_setlcheckstartdate);
			l_StartDateCheck := l_setlcheckstartdate;
			l_EndSddDateCheck := getOrigSettlementDate(l_setlcheckstartdate, 
													ipFundID,
													iptransactiontype,
													ipModuleID,
													opSettlementDate,
													l_derivedSettlementDate);		
		Dbg('l_setlcheckstartdate Derived is : '||l_setlcheckstartdate);
		Dbg('opSettlementDate selected is : '||opSettlementDate || 'And l_count is :: '||l_count);
		End IF;
		IF l_EndSddDateCheck is Null Then
			l_EndSddDateCheck := opSettlementDate;
		End IF;
		Dbg('l_EndSddDateCheck During the start was : '||l_EndSddDateCheck);
		IF l_setlcheckstartdate is Not Null Then				
			While  l_setlcheckstartdate <= l_EndSddDateCheck 
			Loop
				l_isHoliday := False;
				Dbg('l_setlcheckstartdate in the While Loop is :: '||l_setlcheckstartdate || ' And L_Count is :: '||l_count);
				IF sfFmgISHoliday(TO_CHAR(l_setlcheckstartdate, 'dd/mm/yyyy'), tPlatformValue, 'P') 
				Then
					Dbg('Platform Holiday NS  ~  P '||l_setlcheckstartdate);
					IF sfFmgISHoliday(TO_CHAR(l_setlcheckstartdate, 'dd/mm/yyyy'), ipFundId, 'F') THEN
						l_isHoliday := true;
						Dbg('In the While Loop  The Date  '|| l_setlcheckstartdate || '  is Holiday for '||ipFundId);
					ELSIF sfFmgISHoliday(TO_CHAR(l_setlcheckstartdate, 'dd/mm/yyyy'), ipFundbaseccy, 'Y')  and Nvl(ipFBCHolApp,'~') = 'Y'  THEN
						l_isHoliday := true;
						Dbg('In the While Loop ipTransactionCurrency '||ipTransactionCurrency ||' is Holiday');
					ELSIF sfFmgISHoliday(TO_CHAR(l_setlcheckstartdate, 'dd/mm/yyyy'), ipTransactionCurrency, 'Y')  and Nvl(iptbccalendarapp,'~') = 'Y' AND l_setlcheckstartdate = l_EndSddDateCheck THEN
						l_isHoliday := true;
						Dbg('In the While Loop ipFBCHolApp ipFBCHolApp = Y '||ipFundbaseccy ||' is Holiday');
					ELSIF sfFmgISHoliday(TO_CHAR(l_setlcheckstartdate, 'dd/mm/yyyy'), ipFundbaseccy, 'Y')  and Nvl(ipFBCHolApp,'~') = 'O' AND l_setlcheckstartdate = l_EndSddDateCheck  THEN
						l_isHoliday := true;
						Dbg('In the While Loop ipFBCHolApp ipFBCHolApp = O '||ipFundbaseccy ||' is Holiday');
					END IF;
					IF Not l_isHoliday Then							
						l_count := l_count +1;
						Dbg('This is a Nscc Holiday :: So adding the count for :: '||l_setlcheckstartdate||' l_count :: '||l_count);
					End IF;
				END IF;
				l_setlcheckstartdate := l_setlcheckstartdate + 1;
				Dbg('l_setlcheckstartdate After adding a Day ::'||l_setlcheckstartdate||' l_count '||l_count );		
			End Loop; 	
		End IF;
		IF l_StartDateCheck <> l_txnDate Then
			Dbg('Checking Startd date is NSCC Holiday or Not with l_StartDateCheck as '||l_StartDateCheck||' l_txnDate as '||l_txnDate);
			l_isHoliday := False;
			IF sfFmgISHoliday(TO_CHAR(l_txnDate, 'dd/mm/yyyy'), tPlatformValue, 'P') 
				Then
					Dbg('Platform Holiday NS  ~  P For TXN DATE <> Start Date '||l_txnDate);
					IF sfFmgISHoliday(TO_CHAR(l_txnDate, 'dd/mm/yyyy'), ipFundId, 'F') THEN
						l_isHoliday := true;
						Dbg('The Date  '|| l_txnDate || '  is Holiday for '||ipFundId);
					--ELSIF sfFmgISHoliday(TO_CHAR(l_txnDate, 'dd/mm/yyyy'), ipTransactionCurrency, 'Y')  and iptbccalendarapp = 'Y'  THEN
						--IF l_txnDate = l_EndSddDateCheck Then
						--l_isHoliday := true;
						--Dbg('In the While Loop ipTransactionCurrency '||ipTransactionCurrency ||' is Holiday');
						--End IF;
					--ELSIF sfFmgISHoliday(TO_CHAR(l_txnDate, 'dd/mm/yyyy'), ipTransactionCurrency, 'Y')  and iptbccalendarapp = 'Y'  THEN
						--IF l_txnDate = l_EndSddDateCheck Then
						--l_isHoliday := true;
						--Dbg('In the While Loop ipTransactionCurrency '||ipTransactionCurrency ||' is Holiday');
						--End IF;
					END IF;
					IF Not l_isHoliday Then
						l_count := l_count +1;
					End IF;
			END IF;	
		End IF;
		Dbg('Nscc Holidays in between is '||l_count);
		Dbg('**********End of spgetsettlemendt_nscc_custom**************');
	Exception
	When Others Then
		Dbg(Sqlerrm);
		Dbg('Error holiday count is '||l_count );
		opErrorCode := 'I-FAIL';
End pr_NSCC_Holiday_Derivation;
---Start the code...
Begin
	Dbg('**********Start of spgetsettlemendt_nscc_custom**************');
	Dbg('ipFundID for this check is ::::: '||ipFundID);
	Dbg('ipTransactionType for this check is ::::: '||ipTransactionType);
	Dbg('ipRefType for this check is ::::: '||ipRefType);
	Dbg('pkgTransactionBll.pkgTxn.v_ConsolidatedTxnTbl.transactiondate ::::: '||pkgTransactionBll.pkgTxn.v_ConsolidatedTxnTbl.transactiondate);
	Dbg('pkgTransactionBll.pkgTxn.v_ConsolidatedTxnTbl.dealingdate ::::: '||pkgTransactionBll.pkgTxn.v_ConsolidatedTxnTbl.dealingdate);
	Dbg('pkgtransactionbll_h_custom.pkgOriginalDueDate ::::: '||pkgtransactionbll_h_custom.pkgOriginalDueDate);
	Dbg('pkgTransactionBll.pkgTxn.v_ConsolidatedTxnTbl.SettlementDate ::::: '||pkgTransactionBll.pkgTxn.v_ConsolidatedTxnTbl.SettlementDate);
	Dbg('PKGTRANSACTIONBLL.PKGTXNADDINFO.CALLEDFROM '||Pkgtransactionbll.Pkgtxnaddinfo.Calledfrom);
	Dbg('ipTransactionDate for this Check :: '||ipTransactionDate);
	Dbg('ipModuleID :: '||ipModuleID);
	Dbg('Derieved SettlementDate for this Check :: '||opSettlementDate);
	Dbg('pkgBulkAuthorize_h_Custom.pkg_BulkAuthTxnFlag '||pkgBulkAuthorize_h_Custom.pkg_BulkAuthTxnFlag);
	Dbg('Pkgswifttxnupload.Pkcommunicationmode '||Pkgswifttxnupload.Pkcommunicationmode);
	Dbg('ipFBCHolApp '||ipFBCHolApp);	
	Dbg('ipFundbaseccy '||ipFundbaseccy);	
	IF Nvl(Pkgtransactionbll.Pkgtxnaddinfo.Calledfrom, 'F') = 'F'	 Then
		Dbg('Inside the UI Call for pr_Nscc_Holiday_Derivation');
		pr_Nscc_Holiday_Derivation(ipFundID,
								   ipTransactionDate,
								   ipTransactionType,
								   ipTransactionCurrency,
								   ipModuleID,
								   ipRefType,
								   opSettlementDate,
								   tPlatformValue,
								   iptbccalendarapp,
								   opErrorCode,
								   opErrorNumber,
								   opErrorMessage,
								   l_count);
	ElsIF (Nvl(Pkgtransactionbll.Pkgtxnaddinfo.Calledfrom,'~') = 'B' And Nvl(pkgBulkAuthorize_h_Custom.pkg_BulkAuthTxnFlag,'~') = 'Y') Or 
		(Nvl(Pkgtransactionbll.Pkgtxnaddinfo.Calledfrom,'~') = 'B' And Nvl(ipTransactionType,'~') = '02' And Nvl(ipRefType,'~') = 'PS')Then 	
			Dbg('Inside the Bulk Upload Call for pr_Nscc_Holiday_Derivation');
			pr_Nscc_Holiday_Derivation(ipFundID,
								   ipTransactionDate,
								   ipTransactionType,
								   ipTransactionCurrency,
								   ipModuleID,
								   ipRefType,
								   opSettlementDate,
								   tPlatformValue,
								   iptbccalendarapp,
								   opErrorCode,
								   opErrorNumber,
								   opErrorMessage,
								   l_count);
	End If;			
End spgetnsccsdd_custom_wrapper;
/