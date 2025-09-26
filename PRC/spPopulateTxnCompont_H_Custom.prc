CREATE OR REPLACE PROCEDURE spPopulateTxnCompont_H_Custom
/*******************************************************************************************
This source is part of the Oracle FLEXCUBE Investor Services Software System and is copyrighted by Oracle Financial Services Software Limited.

All rights reserved.  No part of this work may be reproduced, stored in a retrieval system, adopted or transmitted
in any form or by any means, electronic, mechanical, photographic, graphic, optic recording or otherwise, translated in
any language or computer language, without the prior written permission of Oracle Financial Services Software Limited.

Oracle Financial Services Software Limited.
10-11, SDF I, SEEPZ, Andheri (East),
Mumbai - 400 096.
India

Copyright © 1995 - 2016 Oracle Financial Services Software Limited.

**  Package Name		:   spPopulateTxnCompont_H_Custom(Stored Procedure)
**  Written by		  :   A.Prathish Kumar
**  Date of creation	:   09-Dec-2003

**Changed By			:   Jayalakshmi
**Change Date		   :   05-Oct-2006
**Reason				:   FCIS6.4 ITR1 SCF#161

**Changed By			:   Shirish
**Change Date		   :   21-Feb-2007
**Reason				:   FCIS6.5 ITR2 SCF#47

**  Module			  :   REPORTS
**  Public Procedure	:
**  Private Functions   :
**  Stored Procs Called :
**  Tables Accessed :

**  DESCRIPTION
**  This procedure is used for population of the aminterface
**  master/detail tables with the allocation details of all transactions
**  that satisfy the parameters that are passed as input. If all such
**  transactions are populated successfully in the tables then output
**  is a 'SUCCESS' else it is a 'FAILURE'. Errors are logged in the
**  aminterface errorlog table.

STUB:
-----

set serverout on size 1000000
declare
  tErrorDescription	   SPResultTbl.Description%TYPE;
  tErrorNumber			SPResultTbl.ErrorNumber%TYPE;
  tErrorCode			  SPResultTbl.ErrorCode%TYPE;
  tErrorProc			  SPResultTbl.ProcedureName%TYPE;
  tAppDate				DATE := '16-JUN-2003';
  tModuleID			   ModuleProfileSyn.ModuleID%TYPE := 'FMGHISL';
begin
  --loop
	  --exit when tAppDate > '16-JUN-2003';
	  --spPopulateTxnComponents (tAppDate, tModuleID, 'KeyString1'
	  --	  , tErrorCode, tErrorDescription, tErrorNumber
	  --	  , tErrorProc);
	  spPopulateTxnComponents (tAppDate, tModuleID, 'KeyString1');
	  --dbms_output.put_line(tErrorCode || ' - ' || tErrorDescription);
	  --exit when tErrorCode <> 'I-SUCCESS';
	  tAppDate := tAppDate + 1;
  --end loop;
exception
  when others then
	  dbg(sqlerrm);
end;
**********************************************************************************************/
/*********************************************************************************
**  DESCRIPTION
**  This procedure is used for population of the TxnComponentsTbl_Custom
**  tables with the allocation details of all transactions
**  that satisfy the parameters that are passed as input. If all such
**  transactions are populated successfully in the tables then output
**  is a 'SUCCESS' else it is a 'FAILURE'. Errors are logged in the
**  aminterface errorlog table.
****************************************************************************/
(ipDate	  IN SysParamTbl.DateToday%TYPE,
 ipModuleID  IN AMInterfaceErrorLogTbl.ModuleID%TYPE,
 ipKeyString IN SPResultTbl.KEYSTRING%TYPE
 --, tErrorCode		  OUT	 SPResultTbl.ErrorCode%TYPE
 --, tErrorDescription	OUT	 SPResultTbl.Description%TYPE
 --, tErrorNumber		OUT	 SPResultTbl.ErrorNumber%TYPE
 --, tErrorProc		  OUT	 SPResultTbl.ProcedureName%TYPE
 --Maruthi@HSBC FCIS UT/1023 Starats -15-Apr-07
,
 ipSourceentityid	IN ConsolidatedTxnTbl.sourceentityid%TYPE DEFAULT NULL,
 ipTransactionnumber IN ConsolidatedTxnTbl.transactionnumber%TYPE DEFAULT NULL,
 ipCommitFlag		IN VARCHAR2 := NULL
 --Maruthi@HSBC FCIS UT/1023 Ends -15-Apr-07
 ) IS

    --Harish@UAT/989 Changes 13-MAY-20 Starts
	--Commenting the below as it is not being used anywhere.
	--CURSOR c_Date IS
		--SELECT DateToday FROM SysParamTbl;
    --Harish@UAT/989 Changes 13-MAY-20 Ends

	--Vasuki On 22/Nov/2004
	--Added the AllocationDate as part of Fetch
	CURSOR c_Transactions IS
		SELECT A.TransactionNumber,
			   A.FundId,
			   A.ToFundId,
			   A.TransactionDate,
			   MAX(B.PriceDate) PriceDate,
			   MAX(c.PriceDate) ToPriceDate,
			   A.GrossAmtInFBCcy,
			   A.NetAmtInFBCcy,
			   A.SettlementAmtInTxnCcy,
			   E.UHAccountType,
			   A.UnitsConfirmed,
			   A.OldTransactionNumber,
			   a.SourceID,
			   SUM(c.ConfirmedUnits) ConfirmedUnits,
			   SUM(c.SwitchToAmount) SwitchToAmount
			   --Sudhakar@AFS-LIVE5.10/129 on 27-Jun-2005 Start
			   --, A.TransactionType, A.TransactionCurrency, A.ExchangeRateApplied, d.EntityID AgentCode
			  ,
			   A.TransactionType,
			   A.TransactionCurrency,
			   NVL(A.ExchangeRateApplied, 1) ExchangeRateApplied,
			   d.EntityID AgentCode
			   --Sudhakar@AFS-LIVE5.10/129 on 27-Jun-2005 End
			  ,
			   A.FromFundPriceBasis,
			   A.ToFundPriceBasis,
			   A.RefType,
			   A.UnitholderId,
			   A.ToUnitholderId
			   --,B.AllocationDate
			  ,
			   a.datealloted AS AllocationDate,
			   b.UnitPrice --Prathish@AFS - BO#212 - 20-Apr-2005
			   --Prathish@AFS - CR44 - 11-Mar-2005 - Start
			  ,
			   a.TransactionSubType,
			   a.IRALiquidationInd,
			   a.ReferenceNumber,
			   a.Maker_ID
			   --Prathish@AFS - CR44 - 11-Mar-2005 - End
			   --Raman Starts Changes on 20-09-2006 For FCIS6.4-HSBC-FS#7.Override Transaction Components
			   --, A.PaymentMode, A.DraweeBankCode --Prathish@AFS - BO#201 - 22-Apr-2005
			  ,
			   A.PaymentMode
			   --Raman Ends Changes on 20-09-2006 For FCIS6.4-HSBC-FS#7.Override Transaction Components
			   --Binoy UAT/3027
			  ,
			   G.COEApplied
		--Binoy UAT/3027
		  FROM ConsolidatedTxnTbl A, AllocationTbl B, AllocationSwitchTbl c, TxnIntermediaryTbl d, UnitholderInfoTbl e, TxndetailsTbl G
		--Prathish@AFS-LIVE5.10/168 - 18-Jul-2005 - Start
		--WHERE A.DateAlloted <= ipDate
		 WHERE A.DateAlloted BETWEEN ADD_MONTHS(ipDate, -3) AND ipDate
			  --Prathish@AFS-LIVE5.10/168 - 18-Jul-2005 - End
			  --WHERE a.TransactionNumber IN ('0320050680100001', '0320050680100001')
			  --AND (TransactionType = '02' OR TransactionType = '03')
		   AND TransactionType IN ('01', '02', '03', '04', '05') --Prathish@AFS - 22-Jun-2004, 12-Aug-2004 Added "05"
			  --WHERE (TransactionType = '02' OR TransactionType = '03')
			  --AND (TransactionType = '04')
		   AND AllotedFlag = 'Y'
		   AND (A.OldTransactionNumber IS NULL
			   --Prathish@AFS-LIVE5.10/168 - 18-Jul-2005 - Start
			   --OR A.TransactionNumber != A.OldTransactionNumber)
			   OR (A.TransactionNumber != A.OldTransactionNumber AND EXISTS
				(SELECT 1 FROM TxnComponentsTbl_Custom F WHERE F.TransactionNumber = A.OldTransactionNumber)))
			  --Prathish@AFS-LIVE5.10/168 - 18-Jul-2005 - End
		   AND A.TransactionNumber = B.TransactionNumber
		   AND A.TransactionNumber = d.TransactionNumber
			  --Binoy UAT/3027
		   --Harish@UAT/989 Changes 13-MAY-20 Starts
		   --AND A.TransactionNumber = G.Transactionnumber(+)
		   AND A.TransactionNumber = G.Transactionnumber
		   --Harish@UAT/989 Changes 13-MAY-20 Ends
			  --Binoy UAT/3027
		   AND d.EntityType = 'A'
		   AND d.FromOrToLeg = 'F'
		   AND A.TransactionNumber = c.TransactionNumber(+)
		   AND A.UnitholderID = E.UnitholderID
		   --AND E.AUTH_STAT = 'A'
			  --Maruthi@HSBC FCIS UT/1023 Starats -15-Apr-07
		   AND A.sourceentityid = NVL(ipSourceentityid, A.sourceentityid)
		   AND A.Transactionnumber = NVL(ipTransactionnumber, A.Transactionnumber)
			  --Maruthi@HSBC FCIS UT/1023 Ends -15-Apr-07
		   AND NOT EXISTS (SELECT 1 FROM TxnComponentsTbl_Custom C WHERE C.TransactionNumber = A.TransactionNumber)
		 GROUP BY A.TransactionNumber,
				  A.FundId,
				  A.ToFundId,
				  A.TransactionDate,
				  A.GrossAmtInFBCcy,
				  A.NetAmtInFBCcy,
				  A.SettlementAmtInTxnCcy,
				  E.UHAccountType,
				  A.UnitsConfirmed,
				  A.OldTransactionNumber,
				  a.SourceID,
				  A.TransactionType,
				  A.TransactionCurrency,
				  NVL(A.ExchangeRateApplied, 1),
				  d.EntityID,
				  A.FromFundPriceBasis,
				  A.ToFundPriceBasis,
				  A.RefType,
				  A.UnitholderId,
				  A.ToUnitholderId,
				  a.datealloted,
				  b.UnitPrice,
				  a.TransactionSubType,
				  a.IRALiquidationInd,
				  a.ReferenceNumber,
				  a.MAKER_ID,
				  A.PaymentMode,
				  G.COEApplied
		 ORDER BY A.FundID, PriceDate;

	CURSOR c_FundPrice(ipFundID FundDemoGraphicsTbl.FundID%TYPE, ipEffectiveDate DATE) IS
		SELECT FundID, DeclaredNAV
		  FROM FundPriceHdrTbl
		 WHERE FundID = ipFundID
			  --Prathish@AFS-LIVE5.10/110 - 14-Jun-2005 - Start
			  --To Handle Xfers and One Legger Xfers
			  --AND EffectiveDate = ipEffectiveDate
		   AND EffectiveDate = (SELECT MAX(EffectiveDate)
								  FROM FundPriceHdrTbl
								 WHERE FundID = ipFundID
								   AND EffectiveDate <= ipEffectiveDate
								   AND Auth_Stat = 'A')
			  --Prathish@AFS-LIVE5.10/110 - 14-Jun-2005 - End
		   AND Auth_Stat = 'A';

	CURSOR c_TxnLoad(ipTxnNumber ConsolidatedTxnTbl.TransactionNumber%TYPE
	--Prathish@HSBC - Universe Upgrade FCIS 6.3 - 15-Sep-2006 - Start
	--, ipFundID FundDemoGraphicsTbl.FundID%TYPE) --Prathish@AFS - 22-Jul-2004
	, ipFundID FundDemoGraphicsTbl.FundID%TYPE, ipTxnType FundLoadTbl.TransactionType%TYPE, ipRefType FundLoadTbl.RefType%TYPE, ipTxnDate ConsolidatedTxnTbl.TransactionDate%TYPE)
	--Prathish@HSBC - Universe Upgrade FCIS 6.3 - 15-Sep-2006 - End
	IS
		SELECT DISTINCT a.FromEntityType,
						a.ToEntityType
						--, a.LoadAmount, a.ReturnValue, a.LoadID --Prathish@AFS - Added LoadID -- 19-Aug-2004
					   ,
						a.LoadAmount,
						a.ReturnValue,
						a.LoadID,
						c.AmountorPercentage,
						a.TransactionAmount --Jayanti@HSBC FCIS6.5 CR462- Added AmountorPercentage -- 15-Jul-2009
					   ,
						--DECODE(ParentLoadID, NULL, 1, 0) TransactionFee --Prathish@AFS - 09-Aug-2004
						Case ParentLoadID When NULL then 1 else 0 end TransactionFee --Prathish@AFS - 09-Aug-2004
		  FROM LoadHistoryTbl a, DerivedLoadTbl b, LoadTbl c --Jayanti@HSBC FCIS6.5 CR462- Added LoadTbl -- 15-Jul-2009
		 WHERE TransactionNumber = ipTxnNumber
			  --Prathish@AFS - 22-Jul-2004 - Start
		   AND FundID = ipFundID
		   AND a.LoadID = b.ParentLoadID(+)
			  --Prathish@AFS - 22-Jul-2004 - End
			  --Jayanti@HSBC FCIS6.5 CR462 - 15-Jul-2009 - Start
		   AND c.LoadID = a.LoadID
			  --Jayanti@HSBC FCIS6.5 CR462 - 15-Jul-2009 - End
		   AND a.LoadID != '1000'
			  --Sudhakar@HSBC FCIS6.5 UAT/1119 Start
		   AND NOT EXISTS (SELECT 1
				  FROM FundLoadTbl c
				 WHERE c.FundID = ipFundID
				   AND c.LoadID = a.LoadID
				   AND c.RuleEffectiveDate = (SELECT MAX(RuleEffectiveDate)
												FROM FundDemoGraphicsTbl d
											   WHERE d.FundID = c.FundID
												 AND d.RuleEffectiveDate <= ipTxnDate
												 --Kiran Karar : J2EEUK Change : 6-July-2020 : Starts
												 --AND d.Auth_stat = 'A'
												 AND d.ONCE_AUTH ='Y' AND d.RECORD_STAT ='O')
												 --Kiran Karar : J2EEUK Change : 6-July-2020 : Ends
					  --AND c.AuthType = 'A'
				   AND c.TransactionType = ipTxnType
				   AND c.RefType = ipRefType
				   AND c.ProcessingFreq = 'P');
	--Sudhakar@HSBC FCIS6.5 UAT/1119 End

	--Sudhakar@HSBC FCIS6.5 UAT/1119 Start
	CURSOR c_EUSDLoad(ipTxnNumber ConsolidatedTxnTbl.TransactionNumber%TYPE, ipFundID FundDemoGraphicsTbl.FundID%TYPE, ipTxnType FundLoadTbl.TransactionType%TYPE, ipRefType FundLoadTbl.RefType%TYPE, ipTxnDate ConsolidatedTxnTbl.TransactionDate%TYPE) IS
		SELECT DISTINCT a.FromEntityType, a.ToEntityType, a.LoadAmount, a.ReturnValue, a.LoadID
		  FROM LoadHistoryTbl a, FundLoadTbl c
		 WHERE TransactionNumber = ipTxnNumber
		   AND a.FundID = ipFundID
		   AND a.FundID = c.FundID
		   AND a.LoadID = c.LoadID
		   AND c.RuleEffectiveDate = (SELECT MAX(RuleEffectiveDate)
										FROM FundDemoGraphicsTbl d
									   WHERE d.FundID = a.FundID
										 AND d.RuleEffectiveDate <= ipTxnDate
										 --Kiran Karar : J2EEUK Change : 6-July-2020 : Starts
										 --AND d.Auth_stat = 'A'
										 AND d.ONCE_AUTH ='Y' AND d.RECORD_STAT ='O')
										 --Kiran Karar : J2EEUK Change : 6-July-2020 : Ends
		   --AND c.Auth_stat = 'A'
		   AND a.LoadID != '1000'
		   AND c.TransactionType = ipTxnType
		   AND c.RefType = ipRefType
		   AND c.ProcessingFreq = 'P';
	--Sudhakar@HSBC FCIS6.5 UAT/1119 End

	--Prathish@AFS - 22-Jul-2004 - Start
    --Harish@UAT/989 Changes 13-MAY-20 Starts
	--Commenting the below as it is not being used anywhere.	
	/*CURSOR c_Load(ipLoadID LoadTbl.LoadID%TYPE) IS
		SELECT a.LoadID, b.ReturnValue
		  FROM LoadTbl a, LoadDetailsTbl b
		 WHERE a.LoadID = b.LoadID
		   AND PriceBasisLoad != 0
		   AND a.LoadID = ipLoadID
		   AND ROWNUM = 1;*/
    --Harish@UAT/989 Changes 13-MAY-20 Ends		   

	CURSOR c_DerivedLoad(ipLoadID DerivedLoadTbl.LoadID%TYPE, ipParentLoadID DerivedLoadTbl.ParentLoadID%TYPE) IS
		SELECT a.LoadPercentage
		  FROM DerivedLoadTbl a
		 WHERE a.LoadID = ipLoadID
		   AND a.ParentLoadID = ipParentLoadID;
	--Prathish@AFS - 22-Jul-2004 - End

	CURSOR c_TxnDerivedLoad(ipTxnNumber ConsolidatedTxnTbl.TransactionNumber%TYPE, ipFundID FundDemoGraphicsTbl.FundID%TYPE) --Prathish@AFS - 22-Jul-2004
	IS
		SELECT FromEntityType, ToEntityType, LoadAmount, LoadID, ParentLoadID --Prathish@AFS - 20-Aug-2004
		  FROM DerivedLoadHistoryTbl
		 WHERE TransactionNumber = ipTxnNumber
			  --Prathish@AFS - 22-Jul-2004 - Start
		   AND FundID = ipFundID
			  --Prathish@AFS - 22-Jul-2004 - End
		   AND (LoadID != '1000' OR ParentLoadID != '1000');

	CURSOR c_FundComponents(ipFundID FundDemoGraphicsTbl.FundID%TYPE, ipEffectiveDate DATE) IS
		SELECT ComponentID, ComponentValue
		  FROM FundPriceComponentTbl
		 WHERE FundID = ipFundID
			  --Prathish@AFS-LIVE5.10/110 - 14-Jun-2005 - Start
			  --To Handle Xfers and One Legger Xfers
			  --AND EffectiveDate = ipEffectiveDate
		   AND EffectiveDate = (SELECT MAX(EffectiveDate)
								  FROM FundPriceHdrTbl
								 WHERE FundID = ipFundID
								   AND EffectiveDate <= ipEffectiveDate
								   AND Auth_stat = 'A')
			  --Prathish@AFS-LIVE5.10/110 - 14-Jun-2005 - End
		   AND Auth_stat = 'A'
		   AND UPPER(ComponentID) NOT LIKE 'TXNBP%'
		   AND UPPER(ComponentID) != 'NAV';

	--Prathish@AFS - BO#201 - 22-Apr-2005 - Start
	CURSOR c_EntityDetails(ipEntityID EntityBaseTbl.EntityID%TYPE, ipEntityType EntityBaseTbl.EntityType%TYPE, ipAccountCcy EntityBankDetailsTbl.AccountCurrency%TYPE) IS
		SELECT D.EntityName,
			   A.AddressLine1,
			   A.AddressLine2,
			   A.AddressLine3,
			   A.AddressLine4,
			   A.ZipCode,
			   A.Country,
			   B.BICCode,
			   C.BankCode,
			   C.AccountNumber,
			   C.AccountName
		  FROM EntityContactInfoTbl A, EntityContactInfoTbl B, EntityBankDetailsTbl C, EntityBaseTbl D
		 WHERE D.EntityType = 'K'
		   AND D.EntityID = C.BANKCODE
		   AND D.Auth_stat = 'A'
		   AND D.EntityID = A.EntityID
		   AND D.EntityType = A.EntityType
			  --AND D.AUTH_STAT = A.AUTH_STAT
		   AND D.ONCE_AUTH = 'Y'
		   AND D.RECORD_STAT = 'O'
		   AND D.EntityID = B.EntityID(+)
		   AND D.EntityType = B.EntityType(+)
			  --AND D.AuthType = B.AuthType (+)
		   AND C.EntityID = ipEntityID
		   AND C.EntityType = ipEntityType
			  --AND C.AuthType = 'A'
		   AND C.AccountCurrency(+) = NVL(ipAccountCcy, '~') --Corrected USD to ipAccountCcy
			  --Anil@AFS-UAT5.10/66 on 10-May-2005 Start >>
		   AND C.BankCode != 'BKSGNABANK'
			  --Anil@AFS-UAT5.10/66 on 10-May-2005 End >>
		   AND C.DefaultDetails != 0
		   AND A.AddressType = 'CO'
		   AND B.AddressType(+) = 'SW';

	--Raman Starts Changes on 20-09-2006 For FCIS6.4-HSBC-FS#7.Override Transaction Components
	CURSOR cur_TxnSettlementTbl(c_TransactionNumber ConsolidatedTxnTbl.TransactionNumber%TYPE) IS
		SELECT DraweeBankCode, SettlementStatus --Vazeem@HSBC FCIS6.5 UAT/2200 11/11/2009
		
		  FROM TxnSettlementTbl
		 WHERE TransactionNumber = c_TransactionNumber;
	--Raman Ends Changes on 20-09-2006 For FCIS6.4-HSBC-FS#7.Override Transaction Components

	tLevelNumber NUMBER;
	tBankCode	EntityTbl.EntityID%TYPE;
	tBankName	EntityTbl.EntityName%TYPE;
	--tParentBankCode,	  EntityTbl.EntityID%TYPE;
	tAddressLine1  EntityContactInfoTbl.AddressLine1%TYPE;
	tAddressLine2  EntityContactInfoTbl.AddressLine2%TYPE;
	tAddressLine3  EntityContactInfoTbl.AddressLine3%TYPE;
	tAddressLine4  EntityContactInfoTbl.AddressLine4%TYPE;
	tZipCode	   EntityContactInfoTbl.ZipCode%TYPE;
	tCountry	   EntityContactInfoTbl.Country%TYPE;
	tBICCode	   EntityContactInfoTbl.BICCode%TYPE;
	tAccountNumber EntityBankDetailsTbl.AccountNumber%TYPE;
	tAccountName   UHBankDetailsTbl.AccountName%TYPE;
	--Prathish@AFS - BO#201 - 22-Apr-2005 - End

	tOldFundID FundDemoGraphicsTbl.FundID%TYPE := NULL;
	tFundID	FundDemoGraphicsTbl.FundID%TYPE := NULL;
	tFBC	   FundDemoGraphicsTbl.FundBaseCurrency%TYPE := NULL;
	tAMCID	 FundDemoGraphicsTbl.AMCID%TYPE := NULL;
    --Harish@UAT/989 Changes 13-MAY-20 Starts
	--Commenting the below variable at it is not being used.
	--tLastPriceDate DATE;
	--Harish@UAT/989 Changes 13-MAY-20 Ends
	tStatus		CHAR(1) := 'N';

	tRoundingMethodForFBC CurrencyTbl.RoundOffTruncate%TYPE;
	tNoOfDecimalsForFBC   CurrencyTbl.NoOfDecimals%TYPE;
	tRoundingMethodForTxn CurrencyTbl.RoundOffTruncate%TYPE;
	tNoOfDecimalsForTxn   CurrencyTbl.NoOfDecimals%TYPE;
	tAmountInFBC		  NUMBER;
    --Harish@UAT/989 Changes 13-MAY-20 Starts
	--Commenting the below variable at it is not being used.
	--tAmountInTxnCcy	   NUMBER;
	--Harish@UAT/989 Changes 13-MAY-20 Ends		
	tSourceID			 DefaultsTbl.DefaultSourceID%TYPE;
	tDeclaredNAV		  FundPriceHdrTbl.DeclaredNAV%TYPE;

	tFundCapital	 NUMBER;
	tTotalFeeAmount  NUMBER;
	tTotalFeePercent NUMBER;

	tAMCComm		NUMBER;
	tNetAMCComm	 NUMBER;
	tAMCCommPercent NUMBER;

	tAgentComm		NUMBER;
	tTotalAgentComm   NUMBER;
	tAgentCommPercent NUMBER;
	tNetAgentComm	 NUMBER;

	tTotalIncentiveAmount  NUMBER;
	tTotalIncentivePercent NUMBER;

	tAMCDiscount		NUMBER;
	tAMCDiscountPercent NUMBER;

	tAgentDiscount		NUMBER;
	tAgentDiscountPercent NUMBER;

	tPriceRounding NUMBER;
	tUnitsRounding NUMBER;

	tSettlementAmt NUMBER;

	tPaidOrReceived	NUMBER;
	tSettlementBasedOn SettlementBasisTbl.SettlementBasedOn%TYPE;

	tShareCapital NUMBER;
	tSharePremium NUMBER;

	--Prathish@AFS - 22-Jul-2004 - Start
	tToFundCapital		   NUMBER;
	tToTotalFeeAmount		NUMBER;
	tToTotalFeePercent	   NUMBER;
	tToTotalIncentiveAmount  NUMBER;
	tToTotalIncentivePercent NUMBER;
	tToPriceRounding		 NUMBER;
	tToUnitsRounding		 NUMBER;
	tToSettlementAmt		 NUMBER;

	tToAMCComm		NUMBER;
	tToNetAMCComm	 NUMBER;
	tToAMCCommPercent NUMBER;

	tToAMCDiscount		NUMBER;
	tToAMCDiscountPercent NUMBER;

	tToAgentDiscount		NUMBER;
	tToAgentDiscountPercent NUMBER;

	tToAgentComm		 NUMBER;
	tToAgentCommPercent  NUMBER;
	tToTotalAgentSharing NUMBER;
	tToAgentSharing	  NUMBER;
	tToNetAgentComm	  NUMBER;
	--Prathish@AFS - 22-Jul-2004 - End

	--Prathish@AFS - 09-Aug-2004 - Start
	tFEL						  NUMBER;
	tOfferCompValue			   NUMBER;
	tTotalDiscount				NUMBER;
	tCancellationTxnNumber		ConsolidatedTxnTbl.TransactionNumber%TYPE;
	tCancellationTxnSettlementAmt NUMBER;
	tMarketAdjustment			 NUMBER;

	tCancellationTxnAMCComm	 NUMBER;
	tCancellationTxnAgentComm   NUMBER;
	tCancellationTxnUnitsRnding NUMBER;
	tCancellationTxnPriceRnding NUMBER;
	tSubTxnSettlementAmt		NUMBER;
	tCancellationTxnFee		 NUMBER;
	tCancellationTxnDisc		NUMBER;

	--Prathish@AFS - CR43 - 03-Jan-2004 - Start
	tCancellationFundCapital	 NUMBER;
	tSubscribedUnits			 NUMBER;
	tCancellationTxnNetAMCComm   NUMBER;
	tCancellationTxnNetAgentComm NUMBER;
	tCancellationTxnAMCDisc	  NUMBER;
	tCancellationTxnAgentDisc	NUMBER;
	--Prathish@AFS - CR43 - 03-Jan-2004 - End

	tSettlementAmountInTxnCcy NUMBER;
	tAgentCommInTxnCcy		NUMBER;
	tTransactionFee		   NUMBER;
	--Prathish@AFS - 09-Aug-2004 - End

	--Prathish@AFS - 20-Aug-2004 - Start
	tFELPercent		NUMBER;
	tAgentSharing	  NUMBER;
	tTotalAgentSharing NUMBER;
	tToTransactionFee  NUMBER := 0;
	tPriceBasisLoad	LoadTbl.LoadID%TYPE;
	--Prathish@AFS - 20-Aug-2004 - End

	tPriceRoundingComp	ParamsTbl.ParamValue%TYPE;
	tSubPriceRoundingComp ParamsTbl.ParamValue%TYPE;
	tRedPriceRoundingComp ParamsTbl.ParamValue%TYPE;

	tOfferComp ParamsTbl.ParamValue%TYPE;
	tBidComp   ParamsTbl.ParamValue%TYPE;

	--Prathish@AFS - 12-Aug-2004 - Start
	tSwitchInComp ParamsTbl.ParamValue%TYPE;
	--Prathish@AFS - 12-Aug-2004 - End

	tOfferPrice   FundPriceComponentTbl.ComponentValue%TYPE;
	tToOfferPrice FundPriceComponentTbl.ComponentValue%TYPE;
	tBidPrice	 FundPriceComponentTbl.ComponentValue%TYPE;

	tErrorCode		SPResultTbl.ErrorCode%TYPE;
	tErrorDescription SPResultTbl.Description%TYPE;
	tErrorNumber	  SPResultTbl.ErrorNumber%TYPE;
	tErrorProc		SPResultTbl.ProcedureName%TYPE;

	tTransactionNumber	ConsolidatedTxnTbl.TransactionNumber%TYPE;
	tTransactionDate	  ConsolidatedTxnTbl.TransactionDate%TYPE;
	tPriceDate			DATE;
	tTransactionCurrency  ConsolidatedTxnTbl.TransactionCurrency%TYPE;
	tOldTransactionNumber ConsolidatedTxnTbl.OldTransactionNumber%TYPE;
	--Prathish@HSBC - Universe Upgrade FCIS 6.3 - 15-Sep-2006 - Start
	tEUSDPerUnit TxnComponentsTbl_custom.EUSDPerUnit%TYPE;
	tEUSDRate	TxnComponentsTbl_custom.EUSDRate%TYPE;
	tEUSDAmount  TxnComponentsTbl_custom.EUSDAmount%TYPE;
	tEUSDComp	ParamsTbl.ParamValue%TYPE;
	--Prathish@HSBC - Universe Upgrade FCIS 6.3 - 15-Sep-2006 - End

	tUserException EXCEPTION;

	tFetchNext EXCEPTION;
	--Thulasiram / Vasuki on 06/Feb/2009 for Prod/1818  Start
	TxnCompNullError EXCEPTION;
	--Thulasiram / Vasuki on 06/Feb/2009 for Prod/1818  End
	/*
	tExchangeRate			   ExchangeRateTbl.BuyRate%Type;
	tExchangeAmt				ConsolidatedTxnTbl.TransactionCurrencyAmount%TYPE;
	tEuroEquivalent			 NUMBER;
	tRateType				   VARCHAR2(1);
	tBuySRCSerialNo			 ExchangeRateTbl.SerialNumber%Type;
	tSellSRCSerialNo			ExchangeRateTbl.SerialNumber%Type;
	tDerivedSRCSerialNo		 ExchangeRateTbl.SerialNumber%Type;
	*/

	--Vasuki@AFS On 04/Oct/2004 Start
	--To Populated Settlement Amount in UH Prefered Currency
	tUHCurrency		  UnitholderDetailtbl.BaseCurrency%TYPE;
	tToUHCurrency		UnitholderDetailtbl.BaseCurrency%TYPE;
	tOldUHId			 UnitholderTbl.UnitholderId%TYPE;
	opnumExchangeRate	ExchangeRateTbl.BuyRate%TYPE;
	tUHSettlementAmt	 NUMBER;
	tToUHSettlementAmt   NUMBER;
	opnumEuroEquivalent  NUMBER;
	opstrRateType		VARCHAR2(1);
	opstrBuySRCSerialNo  ExchangeRateTbl.SerialNumber%TYPE;
	opstrSellSRCSerialNo ExchangeRateTbl.SerialNumber%TYPE;
	opstrDerivedSerialNo ExchangeRateTbl.SerialNumber%TYPE;
	vKeyString		   SPResultTbl.KEYSTRING%TYPE;
	--Vasuki@AFS On 04/Oct/2004 End

	--Vasuki@AFS On 16/Nov/2004 Start
	tFromDeclaredNAV  FundPriceHdrTbl.DeclaredNAV%TYPE;
	tToDeclaredNAV	FundPriceHdrTbl.DeclaredNAV%TYPE;
	tSwitchInBidComp  ParamsTbl.ParamValue%TYPE;
	tSwitchInBidPrice FundPriceComponentTbl.ComponentValue%TYPE;
	--Vasuki@AFS On 16/Nov/2004 End
	--Vasuki On 22/Nov/2004 Start
	tAllocLag	   TxnProcessingRulesTbl.AllocationLag%TYPE;
	tAllocLagBasis  TxnProcessingRulesTbl.Alloclagcalendarbasis%TYPE;
	tAllocBasisDate UHBalLedgerTbl.EntryDate%TYPE;
	--Vasuki On 22/Nov/2004 End

	--Prathish@AFS - CR44 - 11-Mar-2005 - Start	
    --Harish@UAT/989 Changes 13-MAY-20 Starts
	--Commenting the below variable at it is not being used.
	--tReferenceNumber ConsolidatedTxnTbl.ReferenceNumber%TYPE;
	--Harish@UAT/989 Changes 13-MAY-20 Ends		
	tRefDate		 ConsolidatedTxnTbl.ReferenceNumber%TYPE;
	tRefNAV		  FundPriceHdrTbl.DeclaredNAV%TYPE;
	tFMProfitOrLoss  TxnComponentsTbl_custom.FMProfitOrLoss%TYPE;
	--Prathish@AFS - CR44 - 11-Mar-2005 - End

	--Prathish@AFS - BO#212 - 20-Apr-2005 - Start
	tSubsUnitPrice AllocationTbl.UnitPrice%TYPE;
	tCanxPrice	 AllocationTbl.UnitPrice%TYPE;
	--Prathish@AFS - BO#212 - 20-Apr-2005 - End

	tTransactionCharges TxnComponentsTbl_custom.TransactionCharges%TYPE; --Prathish@AFS - 30-Mar-2005
	tPenalty			TxnComponentsTbl_custom.Penalty%TYPE; --Prathish@AFS-LIVE5.10/106 - 24-Jun-2005

	tCancellationTxnGain TxnComponentsTbl_custom.CancellationTxnGain%TYPE; --Sudhakar@AFS-UAT5.10/59 on 03-May-2005

	--Sudhakar@AFS-UAT5.10/78 on 14-May-2005 Start
	tDebitSum  NUMBER;
	tCreditSum NUMBER;
	--Sudhakar@AFS-UAT5.10/78 on 14-May-2005 End
	--Ashok@AFS-LIVE5.10/344 on 15-Feb -2006 Start <<
	tIncome NUMBER;
	--Ashok@AFS-LIVE5.10/344 on 15-Feb -2006 End <<

	--Sudhakar@HSBC FSI Model Office Testing 17-Mar-2006 Start
	tCapitalCount NUMBER;
	tIncomeCount  NUMBER;
	--Sudhakar@HSBC FSI Model Office Testing 17-Mar-2006 End
	--Vazeem@HSBC FCIS6.2 UAT/100 On 12-May-2006 Start
	--Fee to Fund related components
	tFundComm		TxnComponentsTbl_custom.FundComm%TYPE;
	tFundDiscount	TxnComponentsTbl_custom.FundDiscount%TYPE;
	tFundCommPercent TxnComponentsTbl_custom.FundCommPercent%TYPE;
	tFundDiscPercent TxnComponentsTbl_custom.FundDiscPercent%TYPE;
	tNetFundComm	 TxnComponentsTbl_custom.NetFundComm%TYPE;
	tFundAgentComm   NUMBER;
	--Vazeem@HSBC FCIS6.2 UAT/100 On 12-May-2006 End

	--Sudhakar@HSBC FCIS UAT6.2/149  on 03-Jul-2006 Start
	tRoundingSign VARCHAR2(1);
	--Sudhakar@HSBC FCIS UAT6.2/149  on 03-Jul-2006 End
	--Raman Starts Changes on 20-09-2006 For FCIS6.4-HSBC-FS#7.Override Transaction Components
	tHSBCSpecific ClientCtryTbl.FunctionApplicable%TYPE := 0;
	tAFSSpecific  ClientCtryTbl.FunctionApplicable%TYPE := 0;
	--Raman Ends Changes on 20-09-2006 For FCIS6.4-HSBC-FS#7.Override Transaction Components
	--Vazeem@HSBC FCIS6.3 MOCK/443 Start
	tFSISegments NUMBER(3) := 0;
	--Vazeem@HSBC FCIS6.3 MOCK/443 End
	--Sudhakar@HSBC FCIS6.5 UAT/1119 Start
	tAMCAgentLoad  NUMBER := 0;
	tFundAgentLoad NUMBER := 0;
	tUHAgentLoad   NUMBER := 0;
	--Sudhakar@HSBC FCIS6.5 UAT/1119 End

	--Vazeem@HSBC FCIS6.5 UAT/1129 Start
	tTotalTransactionCharges NUMBER := 0;
	--Vazeem@HSBC FCIS6.5 UAT/1129 End

	--Anil@HSBC-SGP Migraton on 24-Nov-2008   Start   >>
	tCanellationTxncharges TxnComponentsTbl_custom.TransactionCharges%TYPE; --Vasuki@AFS-LIVE5.10/303(CR82) On 28/Feb/2006
	tNetAmount			 TxnComponentsTbl_custom.NetAmount%TYPE := 0; --Narmada @AFS-LIVE5.10/380 on 19-JUN-2006
	tNetAmountWithBEL	  TxnComponentsTbl_custom.NetAmountWithBEL%TYPE := 0; --Narmada @AFS-LIVE5.10/380 on 28-JUL-2006
	--Anil@HSBC-SGP Migraton on 24-Nov-2008   End   <<

	--Jayanti@HSBC FCIS6.5 CR462 - 16-Jul-2009 - Start
	tLoadBasisPercent	  NUMBER := 0;
	tSharing			   DerivedLoadTbl.LoadPercentage%TYPE;
	tReturnValue		   LoadHistoryTbl.ReturnValue%TYPE := 0;
	tTotalAgentCommPercent TxnComponentsTbl_custom.AgentCommPercent%TYPE := 0;
	tFundAgentCommPercent  TxnComponentsTbl_custom.FundCommPercent%TYPE := 0;
	tAMCAgentLoadPercent   TxnComponentsTbl_custom.AMCCommPercent%TYPE := 0;
	tFundAgentLoadPercent  TxnComponentsTbl_custom.FundCommPercent%TYPE := 0;
	tUHAgentLoadPercent	TxnComponentsTbl_custom.FundCommPercent%TYPE := 0;
	tToSharing			 DerivedLoadTbl.LoadPercentage%TYPE;
	tToReturnValue		 LoadHistoryTbl.ReturnValue%TYPE := 0;
	tRetvalEqLoadAmt	   NUMBER := 0;
	tCDSCSlabCount		 NUMBER;
	tCDSCRate			  cdscloadhistorytbl_Custom.CDSCRate%TYPE;
	tApplyRetValon		 FundLoadTbl.ApplyRetValon%TYPE;
	--Jayanti@HSBC FCIS6.5 CR462 - 16-Jul-2009 - End
	--Vasuki On 18/Sep/2009 For PROD\2133 Start
	tPrevTransactionnumber   TxnComponentsTbl_custom.TransactionNumber%TYPE;
	tPrevToTransactionnumber TxnComponentsTbl_custom.TransactionNumber%TYPE;
	vAmoutORPercent		  LoadTbl.AmountOrPercentage%TYPE;
	tGrossAmt				NUMBER;
	--Vasuki On 18/Sep/2009 For PROD\2133 End
	--Vazeem@HSBC FCIS6.5 UAT/2178 20/10/2009 Start
	--For a single load, when there are multiple derived loads and only one derived load is 100% sharing and
	--remaining is not shared, then also return value can be taken from the load for calculating the load%.
	--variable tSharing needs to be replaced because tSharing is used inside the loop for each derived load
	--Logic is, if derived load with sharing <> 100 exists, follow the old logic of deriving the load %.
	tblnSharingExists BOOLEAN;
	--Vazeem@HSBC FCIS6.5 UAT/2178 End
	--Binoy UAT/3027
    --Harish@UAT/989 Changes 13-MAY-20 Starts
	--Commenting the below variable at it is not being used.
	--tcoeapplied Txndetailstbl.coeapplied%TYPE := 0;
	--Harish@UAT/989 Changes 13-MAY-20 Ends			
	--Binoy UAT/3027
	--Vipul@HSBC/PROD/3737/QC8011/07-MAR-2012-Start
	tASGRAMCCOMADDIN ClientCtryTbl.FunctionApplicable%TYPE := 0;
	--Vipul@HSBC/PROD/3737/QC8011/07-MAR-2012-End
	--GDTA-14579 :: SHAJI :: CHANGES ON 01-MAY-2025 : STARTS
	tIFDSSourceid	generaloperatingrulestbl.exchangeratesource%TYPE;
	--GDTA-14579 :: SHAJI :: CHANGES ON 01-MAY-2025 : ENDS

	PROCEDURE dbg(p_msg VARCHAR2) IS
		l_Msg VARCHAR2(32767);
	BEGIN
		l_Msg := 'spPopulateTxnCompont_H_Custom ==>' || p_Msg;
		Debug.Pr_Debug('UT', l_Msg);
	END dbg;

BEGIN

	tErrorCode := 'I-SUCCESS';
	--Raman Starts Changes on 20-09-2006 For FCIS6.4-HSBC-FS#7.Override Transaction Components
	spcmncheckclientctry('HSBCSPECIFIC', tHSBCSpecific, ipmoduleid);
	spcmncheckclientctry('AFSSPECIFIC', tAFSSpecific, ipmoduleid);
	--This process should be continued only if HSBCSPECIFIC is set to true or AFSSPECIFIC is set to true
	dbg('tAFSSpecificEntering ' || tAFSSpecific);
	dbg('tHSBCSpecificEntering ' || tHSBCSpecific);
	IF NOT (tAFSSpecific <> 0 OR tHSBCSpecific <> 0) THEN
		tErrorCode		:= 'I-SUCCESS';
		tErrorDescription := 'Activity completed';
		tErrorNumber	  := 20056;
		spInsertResultTbl(tErrorCode, '', tErrorDescription, '', ipKeyString, tErrorNumber);
		RETURN;
	END IF;
	--Raman Ends Changes on 20-09-2006 For FCIS6.4-HSBC-FS#7.Override Transaction Components
	dbg('Entering ');
	BEGIN
		SELECT DefaultSourceID INTO tSourceID FROM DefaultsTbl WHERE FPKey = ipModuleID;
	EXCEPTION
		WHEN OTHERS THEN
			spInsertResultTbl('E-NOTFOUND', 'DefaultsTbl', 'Not a valid Module', 'spPopulateTxnComponents', ipKeyString, '20054');
			dbg(SQLERRM);
			tErrorCode := 'I-FAIL';
			--tErrorDescription := SUBSTR(sqlerrm,1,255);
			tErrorDescription := 'Not a valid Module';
			RAISE tUserException;
	END;

	tSubPriceRoundingComp := 'SUBROUND';
	BEGIN
		SELECT ParamValue INTO tSubPriceRoundingComp FROM ParamsTbl WHERE ParamCode = 'SUBPRICEROUNDINGCOMP';
	EXCEPTION
		WHEN OTHERS THEN
			tSubPriceRoundingComp := 'SUBROUND';
	END;

	tRedPriceRoundingComp := 'REDROUND';
	BEGIN
		SELECT ParamValue INTO tRedPriceRoundingComp FROM ParamsTbl WHERE ParamCode = 'REDPRICEROUNDINGCOMP';
	EXCEPTION
		WHEN OTHERS THEN
			tRedPriceRoundingComp := 'REDROUND';
	END;

	tOfferComp := 'OFFER';
	BEGIN
		SELECT ParamValue INTO tOfferComp FROM ParamsTbl WHERE ParamCode = 'OFFER';
	EXCEPTION
		WHEN OTHERS THEN
			tOfferComp := 'OFFER';
	END;

	tBidComp := 'BID';
	BEGIN
		SELECT ParamValue INTO tBidComp FROM ParamsTbl WHERE ParamCode = 'BID';
	EXCEPTION
		WHEN OTHERS THEN
			tBidComp := 'BID';
	END;
	--Prathish@HSBC - Universe Upgrade FCIS 6.3 - 15-Sep-2006 - Start
	--Sudhakar@HSBC FCIS6.5 UAT/1078 on 15-May-2007 Start
	--Defaulting value as TIS for EUSD Taxable Income per Share component
	--tEUSDComp := 'EUSD';
	tEUSDComp := 'TIS';
	--Sudhakar@HSBC FCIS6.5 UAT/1078 on 15-May-2007 End
	BEGIN
		SELECT ParamValue INTO tEUSDComp FROM ParamsTbl WHERE ParamCode = 'EUSDCOMP';
	EXCEPTION
		WHEN OTHERS THEN
			--tEUSDComp := 'EUSD';
			tEUSDComp := 'TIS';
	END;
	--Prathish@HSBC - Universe Upgrade FCIS 6.3 - 15-Sep-2006 - End

	--Vasuki@AFS On 16/Nov/2004 Start
	tSwitchInBidComp := tBidComp;
	--Vasuki@AFS On 16/Nov/2004 End

	--Prathish@AFS - 12-Aug-2004 - Start
	tSwitchInComp := 'SWITCHIN';
	BEGIN
		SELECT ParamValue INTO tSwitchInComp FROM ParamsTbl WHERE ParamCode = 'SWITCHIN';
	EXCEPTION
		WHEN OTHERS THEN
			tSwitchInComp := 'SWITCHIN';
	END;
	--Prathish@AFS - 12-Aug-2004 - End
	dbg('b4 Entering Transactions ');
	--Vazeem@HSBC FCIS6.3 MOCK/443 Start
	BEGIN
		SELECT INSTR(A.PARAMTEXT, B.INSTALLEDENTITYID)
		  INTO tFSISegments
		  FROM PARAMSTBL A, FCISINSTALLEDENTITYTBL B
		 WHERE A.PARAMCODE = 'FSISEGMENTS'
		   AND A.PARAMLANGUAGE = (SELECT LANGUAGECODE FROM LANGSUPPORTTBL WHERE DEFAULTLANG <> 0);
	EXCEPTION
		WHEN OTHERS THEN
			tFSISegments := 0;
	END;
	--Vazeem@HSBC FCIS6.3 MOCK/443 End
	FOR EachRec IN c_Transactions
	LOOP
		dbg('Entering Transactions ' || EachRec.TransactionNumber);
		BEGIN
			IF EachRec.OldTransactionNumber IS NOT NULL THEN
				INSERT INTO TxnComponentsTbl_custom
					(TransactionNumber,
					 TransactionDate,
					 PriceDate,
					 FundID,
					 TxnCcy,
					 TxnStatus,
					 OldTransactionNumber,
					 SettlementAmount,
					 FundCapital,
					 TotalFeeAmount,
					 TotalFeePercent,
					 AMCComm,
					 AMCCommPercent,
					 AgentComm,
					 AgentCommPercent,
					 TotalIncentiveAmount,
					 TotalIncentivePercent,
					 AMCDiscount,
					 AMCDiscountPercent,
					 AgentDiscount,
					 AgentDiscountPercent,
					 NetAMCComm,
					 NetAgentComm,
					 PriceRounding,
					 UnitRounding,
					 TransactionCharges,
					 Penalty,
					 AgentPenalty,
					 AMCPenalty,
					 BackEndLoad,
					 AgentBackEndLoad,
					 AMCBackEndLoad,
					 FundBackEndLoad,
					 ShareCapital,
					 SharePremium,
					 Units,
					 ToFundCapital,
					 ToAMCComm,
					 ToAMCCommPercent,
					 ToAgentComm,
					 ToAgentCommPercent,
					 ToAMCDiscount,
					 ToAMCDiscountPercent,
					 ToAgentDiscount,
					 ToAgentDiscountPercent,
					 ToNetAMCComm,
					 ToNetAgentComm,
					 ActualSettlementAmount,
					 SwitchInFeeAmount,
					 SwitchIncentiveAmount,
					 SwitchInFeePercent,
					 SwitchInIncentivePercent,
					 ToUnitsRounding,
					 SwitchInPriceRounding,
					 OfferPrice,
					 BidPrice,
					 SwitchInOfferPrice
					 --Prathish@AFS - 09-Aug-2004 - Start
					,
					 FrontEndLoad,
					 TotalDiscount,
					 CancellationSettlementAmt,
					 MarketAdjustment,
					 CancellationTxnAMCComm,
					 CancellationTxnAgentComm,
					 SettlementAmountInTxnCcy,
					 AgentCommInTxnCcy,
					 TransactionFee
					 --Prathish@AFS - 09-Aug-2004 - End
					 --Prathish@AFS - 20-Aug-2004 - Start
					,
					 AgentSharing,
					 SwitchInAgentSharing,
					 SwitchInTransactionFee,
					 SwitchInUnits,
					 SwitchInFundID
					 --Prathish@AFS - 20-Aug-2004 - End
					 --Prathish@AFS - 30-Nov-2004 - Start
					,
					 SettleAmtinUHCcy,
					 SettleAmtinToUHCcy,
					 DeclaredNAV,
					 SwitchInDeclaredNAV,
					 SwitchInBidPrice
					 --Prathish@AFS - 30-Nov-2004 - End
					,
					 SettlementBasis --Prathish@AFS - 23-Dec-2004
					,
					 FMProfitOrLoss --Prathish@AFS - CR44 - 11-Mar-2005
					,
					 CancellationPrice --Prathish@AFS - BO#212 - 20-Apr-2005
					,
					 CancellationTxnGain --Sudhakar@AFS-UAT5.10/59 on 03-May-2005
					 --Ashok@AFS-LIVE5.10/344 on 15-Feb -2006 Start <<
					,
					 Income
					 --Ashok@AFS-LIVE5.10/344 on 15-Feb -2006 End <<
					 --Vazeem@HSBC FCIS6.2 UAT/100 On 12-May-2006 Start
					,
					 FundComm,
					 FundCommPercent,
					 FundDiscount,
					 FundDiscPercent,
					 NetFundComm
					 --Vazeem@HSBC FCIS6.2 UAT/100 On 12-May-2006 End
					 --Prathish@HSBC - Universe Upgrade FCIS 6.3 - 15-Sep-2006 - Start
					,
					 EUSDPerUnit,
					 EUSDRate,
					 EUSDAmount
					 --Prathish@HSBC - Universe Upgrade FCIS 6.3 - 15-Sep-2006 - End
					 --Anil@HSBC-SGP Migraton on 24-Nov-2008 Start   >>
					 --Narmada @AFS-LIVE5.10/380 on 19-JUN-2006 Start   <<
					,
					 NetAmount,
					 NetAmountWithBEL
					 --Narmada @AFS-LIVE5.10/380 on 28-JUL-2006 End	   >>
					 --Anil@HSBC-SGP Migraton on 24-Nov-2008	End	 <<
					 )
					SELECT EachRec.TransactionNumber,
						   TransactionDate,
						   PriceDate,
						   FundID,
						   TxnCcy,
						   'R',
						   OldTransactionNumber,
						   -1 * SettlementAmount,
						   -1 * FundCapital,
						   -1 * TotalFeeAmount,
						   -1 * TotalFeePercent,
						   -1 * AMCComm,
						   -1 * AMCCommPercent,
						   -1 * AgentComm,
						   -1 * AgentCommPercent,
						   -1 * TotalIncentiveAmount,
						   -1 * TotalIncentivePercent,
						   -1 * AMCDiscount,
						   -1 * AMCDiscountPercent,
						   -1 * AgentDiscount,
						   -1 * AgentDiscountPercent,
						   -1 * NetAMCComm,
						   -1 * NetAgentComm,
						   -1 * PriceRounding,
						   -1 * UnitRounding,
						   -1 * TransactionCharges,
						   -1 * Penalty,
						   -1 * AgentPenalty,
						   -1 * AMCPenalty,
						   -1 * BackEndLoad,
						   -1 * AgentBackEndLoad,
						   -1 * AMCBackEndLoad,
						   -1 * FundBackEndLoad,
						   -1 * ShareCapital,
						   -1 * SharePremium,
						   -1 * Units,
						   -1 * ToFundCapital,
						   -1 * ToAMCComm,
						   -1 * ToAMCCommPercent,
						   -1 * ToAgentComm,
						   -1 * ToAgentCommPercent,
						   -1 * ToAMCDiscount,
						   -1 * ToAMCDiscountPercent,
						   -1 * ToAgentDiscount,
						   -1 * ToAgentDiscountPercent,
						   -1 * ToNetAMCComm,
						   -1 * ToNetAgentComm,
						   -1 * ActualSettlementAmount,
						   -1 * SwitchInFeeAmount,
						   -1 * SwitchIncentiveAmount,
						   -1 * SwitchInFeePercent,
						   -1 * SwitchInIncentivePercent,
						   -1 * ToUnitsRounding,
						   -1 * SwitchInPriceRounding,
						   OfferPrice,
						   BidPrice,
						   SwitchInOfferPrice
						   --Prathish@AFS - 09-Aug-2004 - Start
						  ,
						   -1 * FrontEndLoad,
						   -1 * TotalDiscount,
						   -1 * CancellationSettlementAmt,
						   -1 * MarketAdjustment,
						   -1 * CancellationTxnAMCComm,
						   -1 * CancellationTxnAgentComm,
						   -1 * SettlementAmountInTxnCcy,
						   -1 * AgentCommInTxnCcy,
						   -1 * TransactionFee
						   --Prathish@AFS - 09-Aug-2004 - End
						   --Prathish@AFS - 20-Aug-2004 - Start
						  ,
						   -1 * AgentSharing,
						   -1 * SwitchInAgentSharing,
						   -1 * SwitchInTransactionFee,
						   -1 * SwitchInUnits,
						   SwitchInFundID
						   --Prathish@AFS - 20-Aug-2004 - End
						   --Prathish@AFS - 30-Nov-2004 - Start
						  ,
						   -1 * SettleAmtinUHCcy,
						   -1 * SettleAmtinToUHCcy,
						   DeclaredNAV,
						   SwitchInDeclaredNAV,
						   SwitchInBidPrice
						   --Prathish@AFS - 30-Nov-2004 - End
						  ,
						   SettlementBasis --Prathish@AFS - 23-Dec-2004
						  ,
						   -1 * FMProfitOrLoss --Prathish@AFS - CR44 - 11-Mar-2005
						  ,
						   CancellationPrice --Prathish@AFS - BO#212 - 20-Apr-2005
						  ,
						   -1 * CancellationTxnGain --Sudhakar@AFS-UAT5.10/59 on 03-May-2005
						   --Ashok@AFS-LIVE5.10/344 on 15-Feb -2006 Start <<
						  ,
						   -1 * Income
						   --Ashok@AFS-LIVE5.10/344 on 15-Feb -2006 End <<
						   --Vazeem@HSBC FCIS6.2 UAT/100 On 12-May-2006 Start
						  ,
						   -1 * FundComm,
						   -1 * FundCommPercent,
						   -1 * FundDiscount,
						   -1 * FundDiscPercent,
						   -1 * NetFundComm
						   --Vazeem@HSBC FCIS6.2 UAT/100 On 12-May-2006 End
						   --Prathish@HSBC - Universe Upgrade FCIS 6.3 - 15-Sep-2006 - Start
						  ,
						   -1 * EUSDPerUnit,
						   -1 * EUSDRate,
						   -1 * EUSDAmount
						   --Prathish@HSBC - Universe Upgrade FCIS 6.3 - 15-Sep-2006 - End
						   --Anil@HSBC-SGP Migraton on 24-Nov-2008 Start   >>
						   --Narmada @AFS-LIVE5.10/380 on 19-JUN-2006 Start   <<
						  ,
						   -1 * NetAmount,
						   -1 * NetAmountWithBEL
					--Narmada @AFS-LIVE5.10/380 on 28-JUL-2006 End	   >>
					--Anil@HSBC-SGP Migraton on 24-Nov-2008 End   <<
					  FROM TxnComponentsTbl_custom
					 WHERE TransactionNumber = EachRec.OldTransactionNumber;
			
				UPDATE TxnComponentsTbl_custom SET TxnStatus = 'R' WHERE TransactionNumber = EachRec.OldTransactionNumber;
			
				--Prathish@AFS - BO#201 - 22-Apr-2005 - Start
				IF tAFSSpecific <> 0 THEN
					--Vazeem@HSBC FCIS6.5 UAT/2200 11/11/2009 Added AFS check
				
					INSERT INTO TxnIntermediaryBankDetailsTbl
						(TransactionNumber,
						 LevelNumber,
						 BankCode,
						 BankName,
						 AddressLine1,
						 AddressLine2,
						 AddressLine3,
						 AddressLine4,
						 ZipCode,
						 Country,
						 BICCode,
						 AccountNumber,
						 AccountName)
						SELECT EachRec.TransactionNumber,
							   LevelNumber,
							   BankCode,
							   BankName,
							   AddressLine1,
							   AddressLine2,
							   AddressLine3,
							   AddressLine4,
							   ZipCode,
							   Country,
							   BICCode,
							   AccountNumber,
							   AccountName
						  FROM TxnIntermediaryBankDetailsTbl
						 WHERE TransactionNumber = EachRec.OldTransactionNumber;
				END IF;
				--Prathish@AFS - BO#201 - 22-Apr-2005 - End
				RAISE tFetchNext;
			END IF;
		
			tFundID := EachRec.FundID;
			Dbg('Fund ID :: ' || tFundID);
			--Vasuki On 05/Nov/2004 Start
			--This Nee not be assgined as it is fetched
			--tLastPriceDate := EachRec.PriceDate;
			--Vasuki On 05/Nov/2004 End
			IF NVL(tOldFundID, '~') = tFundID THEN
				NULL;
			ELSE
				tOldFundID := EachRec.FundID;
				BEGIN
				
					--Vasuki On 22/Nov/2004 Start
					--Used the different Logic to Find the BackDated Txns
					--as the existing logic couldn't be used for Regenration
					/*
					BEGIN
						SELECT Distinct LastPriceDate, FundBaseCurrency, A.AMCID
						INTO tLastPriceDate, tFBC, tAMCID
						FROM FundDemoGraphicsTbl A, SpecificFundPriceDateSetupTbl B
						WHERE A.FundID = tOldFundID
							AND B.FundID = tOldFundID
							AND A.RuleEffectiveDate = B.RuleEffectiveDate
							AND A.AuthType = 'A'
							AND B.AuthType = 'A'
							--AND FundEnabled != 0
							AND LatestRule != 0;
					EXCEPTION
						WHEN OTHERS THEN
							tLastPriceDate := EachRec.PriceDate;
					END;
					*/
					BEGIN
						SELECT DISTINCT AllocationLag, Alloclagcalendarbasis
						  INTO tAllocLag, tAllocLagBasis
						  FROM TxnProcessingRulesTbl a
						 WHERE a.FundId = tOldFundID
						   AND a.Transactiontype IN ('01', '02')
							  --Vipul@Hsbc PROD\5019 on 10-Nov-2014 Start
							  --AND AuthType = 'A'
							  --Vipul@Hsbc PROD\5019 on 10-Nov-2014 End
							  --Vaz@HSBC SFR#262 Start
						   /*AND a.RuleeffectiveDate = (SELECT RuleeffectiveDate
														FROM FundDemographicsTbl b
													   WHERE b.FundId = a.Fundid
														 AND LatestRule <> '0');*/
							AND a.RuleEffectiveDate = (Select Max(RuleEffectiveDate) 
														From FundDemographicsTbl b
														Where b.Fundid = a.Fundid
														And   b.RuleEffectiveDate <= EachRec.TransactionDate
														--Kiran Karar : J2EEUK Change : 6-July-2020 : Starts
														AND b.ONCE_AUTH ='Y' AND b.RECORD_STAT ='O'
														--Kiran Karar : J2EEUK Change : 6-July-2020 : Ends
													)
													;
							--Vaz@HSBC SFR#262 End
					EXCEPTION
						WHEN OTHERS THEN
							spInsertResultTbl('E-NOTFOUND', 'TPRtbl', 'Allocation Lag Not Found', 'spPopulateTxnComponents', ipKeyString, '20054');
							dbg(SQLERRM);
							tErrorCode := 'I-FAIL';
							--tErrorDescription := SUBSTR(sqlerrm,1,255);
							tErrorDescription := 'Allocation Lag Not Found' || tOldFundID;
							RAISE tUserException;
					END;
					--Vasuki On 22/Nov/2004 End
				
					SELECT FundBaseCurrency, A.AMCID
					  INTO tFBC, tAMCID
					  FROM FundDemoGraphicsTbl A
					 WHERE A.FundID = tOldFundID
					   AND A.AUTH_STAT = 'A'
						  --AND FundEnabled != 0
						--Vaz@HSBC SFR#262 Start
					   --AND LatestRule != 0;
					   AND a.RuleEffectiveDate = (Select Max(RuleEffectiveDate) 
														From FundDemographicsTbl b
														Where b.Fundid = a.Fundid
														And   b.RuleEffectiveDate <= EachRec.TransactionDate
														--Kiran Karar : J2EEUK Change : 6-July-2020 : Starts
														AND b.ONCE_AUTH ='Y' AND b.RECORD_STAT ='O'
														--Kiran Karar : J2EEUK Change : 6-July-2020 : Ends
												)
												;
				
					SELECT RoundOffTruncate, NoOfDecimals INTO tRoundingMethodForFBC, tNoOfDecimalsForFBC FROM CurrencyTbl WHERE CurrencyCode = tFBC;
				
				EXCEPTION
					WHEN OTHERS THEN
						spInsertResultTbl('E-NOTFOUND',
										  'FDR/CurrencyTbl',
										  'Not a valid enabled Fund',
										  'spPopulateTxnComponents',
										  ipKeyString,
										  '20054');
						dbg(SQLERRM);
						tErrorCode := 'I-FAIL';
						--tErrorDescription := SUBSTR(sqlerrm,1,255);
						tErrorDescription := 'Not a valid enabled Fund' || tOldFundID || tFBC;
						RAISE tUserException;
				END;
			END IF;
		
			--Prathish@AFS - 09-Aug-2004 - Start
			tRoundingMethodForTxn := tRoundingMethodForFBC;
			tNoOfDecimalsForTxn   := tNoOfDecimalsForFBC;
		
			IF tFBC != EachRec.TransactionCurrency THEN
				BEGIN
					SELECT RoundOffTruncate, NoOfDecimals
					  INTO tRoundingMethodForTxn, tNoOfDecimalsForTxn
					  FROM CurrencyTbl
					 WHERE CurrencyCode = EachRec.TransactionCurrency;
				EXCEPTION
					WHEN OTHERS THEN
						spInsertResultTbl('E-NOTFOUND', 'FDR/CurrencyTbl', 'Not a valid Currency ', 'spPopulateTxnComponents', ipKeyString, '20054');
						dbg(SQLERRM);
						tErrorCode := 'I-FAIL';
						--tErrorDescription := SUBSTR(sqlerrm,1,255);
						tErrorDescription := 'Not a valid enabled Currency 1' || EachRec.TransactionCurrency;
						RAISE tUserException;
				END;
			END IF;
			--Prathish@AFS - 09-Aug-2004 - End
		
			--Vasuki@AFS On 04/Oct/2004 Start
			IF EachRec.UnitholderId <> NVL(tOldUHId, '*') THEN
				BEGIN
					SELECT BaseCurrency INTO tUHCurrency FROM UnitholderDetailTbl WHERE UnitholderId = EachRec.UnitholderId;
					--AND AUTH_STAT= 'A';
				EXCEPTION
					WHEN OTHERS THEN
						spInsertResultTbl('E-NOTFOUND',
										  'UnitholderDetailTbl',
										  'Unitholder Base Currency Not Found',
										  'spPopulateTxnComponents',
										  ipKeyString,
										  '20054');
						dbg(SQLERRM);
						tErrorCode := 'I-FAIL';
						--tErrorDescription := SUBSTR(sqlerrm,1,255);
						tErrorDescription := 'Unitholder Base Currency Not Found' || EachRec.UnitholderId;
						RAISE tUserException;
				END;
			
			END IF;
		
			IF EachRec.Transactiontype = '05' THEN
				BEGIN
					SELECT BaseCurrency INTO tToUHCurrency FROM UnitholderDetailTbl WHERE UnitholderId = EachRec.ToUnitholderId;
					--AND AUTH_STAT= 'A';
				EXCEPTION
					WHEN OTHERS THEN
						spInsertResultTbl('E-NOTFOUND',
										  'UnitholderDetailTbl',
										  'Unitholder Base Currency Not Found',
										  'spPopulateTxnComponents',
										  ipKeyString,
										  '20054');
						dbg(SQLERRM);
						tErrorCode := 'I-FAIL';
						--tErrorDescription := SUBSTR(sqlerrm,1,255);
						tErrorDescription := 'Unitholder Base Currency Not Found' || EachRec.UnitholderId;
						RAISE tUserException;
				END;
			END IF;
			--Vasuki@AFS On 04/Oct/2004 End
		
			IF EachRec.OldTransactionNumber IS NULL THEN
				--Vasuki On 22/Nov/2004 Start
			
				IF tAllocLagBasis = 'F' THEN
					spFmgGetNextWorkDate(EachRec.PriceDate,
										 tAllocLag,
										 tAllocBasisDate,
										 tErrorCode,
										 tErrorDescription,
										 ipModuleID,
										 EachRec.FundId,
										 'F');
					--Malar@HSBC FCIS6.5 UAT/2471 -  CRF2408 Start
				ELSIF tAllocLagBasis = 'M' THEN
					dbg('tAMCID ' || tAMCID);
					spFmgGetNextWorkDate(EachRec.PriceDate, tAllocLag, tAllocBasisDate, tErrorCode, tErrorDescription, ipModuleID, tAMCID, 'M');
				
					--Malar@HSBC FCIS6.5 UAT/2471 -  CRF2408 End
				ELSE
					spFmgGetNextWorkDate(EachRec.PriceDate, tAllocLag, tAllocBasisDate, tErrorCode, tErrorDescription, ipModuleID, 'SYSTEM', 'S');
				END IF;
			
				IF tErrorCode <> 'I-SUCCESS' THEN
					RAISE tUserException;
				END IF;
			
				/*IF tLastPriceDate = EachRec.PriceDate THEN
					tStatus := 'N';
				ELSE
					tStatus := 'B';
				END IF;*/
			
				IF tAllocBasisDate = EachRec.AllocationDate THEN
					tStatus := 'N';
				ELSE
					tStatus := 'B';
				END IF;
				--Vasuki On 22/Nov/2004 End
			
				dbg('tStatus ' || tStatus);
				dbg('tAllocBasisDate ' || tAllocBasisDate);
				dbg('EachRec.AllocationDate ' || EachRec.AllocationDate);
			
				tTransactionNumber := EachRec.TransactionNumber;
			ELSE
				tStatus			:= 'R';
				tTransactionNumber := EachRec.OldTransactionNumber;
				UPDATE TxnComponentsTbl_custom SET TxnStatus = 'R' WHERE TransactionNumber = EachRec.OldTransactionNumber;
			END IF;
		
			--Sudhakar@HSBC FCIS6.5 UAT/1119  Start
		
			--Anil@HSBC-SGP Migraton on 24-Nov-2008  Start >>
			tSettlementBasedOn	 := NULL;
			tCanellationTxncharges := 0; --Vasuki@AFS-LIVE5.10/303(CR82) On 28/Feb/2006
			--Anil@HSBC-SGP Migraton on 24-Nov-2008  End	 <<
		
			--tSettlementBasedOn := 'G';	--Vazeem@HSBC FCIS6.5 UAT/1967 Commented.
		
			--Anil@HSBC-SGP Migraton on 24-Nov-2008   Start   >>
			--For Sg, the Settlement Basis should be considered from Setup....
			--Jose@HSBC FCIS6.5 UAT/2656 starts
			--IF tAFSSpecific <> 0 THEN
			--Jose@HSBC FCIS6.5 UAT/2656 ends
		
			--Required for Migration purpose......
			/*
			IF EachRec.MakerID = 'MIGRATION' THEN
				BEGIN
					SELECT SettlementBasis INTO tSettlementBasedOn
					FROM DM_TxnMigrationTbl
					WHERE TxnNumber = EachRec.TransactionNumber;
				EXCEPTION
					WHEN NO_DATA_FOUND THEN
						tSettlementBasedOn := NULL;
				END;
			END IF;*/
		
			IF tSettlementBasedOn IS NULL THEN
				--Prathish@AFS-LIVE5.10/116 - 17-Jun-2005 - Start
				IF EachRec.RefType = 'PS' AND EachRec.TransactionType = '02' THEN
					tSettlementBasedOn := 'G';
				ELSE
					--Prathish@AFS-LIVE5.10/116 - 17-Jun-2005 - End
					BEGIN
						SELECT DISTINCT SettlementBasedOn
						  INTO tSettlementBasedOn
						  FROM SettlementBasisTbl
						 WHERE AgentCode = EachRec.AgentCode
						   AND AMCID = tAMCID
						   AND EffectiveDate = (SELECT MAX(EffectiveDate)
												  FROM SettlementBasisTbl
												 WHERE AgentCode = EachRec.AgentCode
												   AND AUTH_STAT = 'A'
													  --Anil@AFS-LIVE5.10/442 on 05-Nov-2006 Start  >>
													  --Considering the effective rules as of the transaction date
												   AND AMCID = tAMCID
												   AND AccountType = EachRec.UHAccountType
												   AND EffectiveDate <= EachRec.Transactiondate)
							  --Anil@AFS-LIVE5.10/442 on 05-Nov-2006 End	  <<
						   AND AccountType = EachRec.UHAccountType
						   AND Auth_Stat = 'A';
					EXCEPTION
						WHEN NO_DATA_FOUND THEN
							tSettlementBasedOn := 'G';
					END;
				END IF; --Prathish@AFS-LIVE5.10/116 - 17-Jun-2005
			END IF;
			--Vazeem@HSBC FCIS6.5 UAT/1967 Start
			--Jose@HSBC FCIS6.5 UAT/2656 starts
			--ELSE
			-- tSettlementBasedOn := 'G';
			--Vazeem@HSBC FCIS6.5 UAT/1967 End
			--END IF;
			--Jose@HSBC FCIS6.5 UAT/2656 ends
			--Anil@HSBC-SGP Migraton on 24-Nov-2008  End	 <<
			--Sudhakar@HSBC FCIS6.5 UAT/1119 End
		
			IF EachRec.TransactionType = '01' OR EachRec.TransactionType = '02' THEN
				tSettlementAmt := EachRec.GrossAmtInFBCcy;
			ELSE
				tSettlementAmt := EachRec.NetAmtInFBCcy;
			END IF;
		
			--Vasuki On 18/Sep/2009 For PROD\2133 Start
			--Commision percentage for Redemption transactions should be calculated on Gross amount as
			--all the loads are calculated based on Gross amount
			tGrossAmt := EachRec.GrossAmtInFBCcy;
			--Vasuki On 18/Sep/2009 For PROD\2133 End
		
			dbg('Before Calculating UHSettlement Currency:' || tUHCurrency || ' Vs ' || tFBC || ' For :' || tSettlementAmt);
			--GDTA-14579 :: SHAJI :: CHANGES ON 01-MAY-2025 : STARTS
			Begin
			  -- getting GOFXSOURCE source id
			  Select paramtext
				into tIFDSSourceid
				From paramstbl
			   Where Paramcode = 'GOFXSOURCE'
				 And ParamLanguage = pkgGlobal.Language
				 AND ParamValue =
					 (SELECT InstalledEntityID FROM FCISInstalledEntityTbl);
			  DBG('tIFDSSourceid - SH1 - '||tIFDSSourceid);
			  -- if txn source id = GOFXSOURCE source id
			  if eachrec.sourceid = tIFDSSourceid then
				DBG('eachrec.sourceid = tIFDSSourceid');
				-- getting FUND FULE GOR source id of the txn fundid
				select b.exchangeratesource
				  into tIFDSSourceid
				  from funddemographicstbl a, generaloperatingrulestbl b
				 where a.fundid = b.fundid
				   and a.ruleeffectivedate = b.ruleeffectivedate
				   and a.fundid = eachrec.fundid
				   and a.latestrule <> 0;
				DBG('tIFDSSourceid - SH2 - '||tIFDSSourceid);
				-- assigning GOR soure id as txn source ID
				eachrec.sourceid := tIFDSSourceid;
				DBG('eachrec.sourceid - SH2 - '||eachrec.sourceid);
			  end if;
			Exception
			  When Others Then
				tIFDSSourceid := Null;
			End;
			--GDTA-14579 :: SHAJI :: CHANGES ON 01-MAY-2025 : ENDS
  
			tUHSettlementAmt := 0;
			vKeyString	   := ipKeyString;
			IF tUHCurrency <> tFBC THEN
				Pkgmccy.spCalcExchAmt(tUHCurrency,
									  tFBC,
									  NVL(EachRec.SourceId, tSourceID),
									  tSettlementAmt,
									  TRUE,
									  Eachrec.TransactionDate,
									  ipDate,
									  'E',
									  vKeyString,
									  'SYSTEM',
									  opnumExchangeRate,
									  tUHSettlementAmt,
									  opnumEuroEquivalent,
									  opstrRateType,
									  opstrBuySRCSerialNo,
									  opstrSellSRCSerialNo,
									  opstrDerivedSerialNo,
									  tErrorCode,
									  tErrorNumber,
									  tErrorDescription,
									  tErrorProc);
				IF tErrorCode <> 'I-SUCCESS' THEN
					--Prathish@AFS - Temp Fix - Start
					--RAISE tUserException;
					tUHSettlementAmt := NULL;
					--Prathish@AFS - Temp Fix - End
					--Tarun@HSBC UAT/447 Changes 28-Sep-2018 Start
					spInsertEODErrorLogTbl(EachRec.TransactionNumber,
							   EachRec.UnitholderID || EachRec.FundID,
							   tErrorCode,
							   tErrorNumber,
							   tErrorDescription,
							   ipDate,
							   ipDate,
							   'spPopulateTxnCompont_H_Custom',
							   'UserID');
					
					tErrorCode := 'I-SUCCESS';
					RAISE tFetchNext;
					--Tarun@HSBC UAT/447 Changes 28-Sep-2018 End
				END IF;
			ELSE
				tUHSettlementAmt := tSettlementAmt;
			END IF;
			dbg('After Calculating UHSettlement Currency');
			dbg('tUHSettlementAmt=' || tUHSettlementAmt);
		
			tToUHSettlementAmt := 0;
			dbg('tToUHCurrency=' || tToUHCurrency);
			dbg('tSettlementAmt=' || tSettlementAmt);
		
			IF EachRec.TransactionType = '05' THEN
				IF tToUHCurrency = tFBC THEN
					tToUHSettlementAmt := tSettlementAmt;
				ELSIF tToUHCurrency = tUHCurrency THEN
					tToUHSettlementAmt := tUHSettlementAmt;
				ELSE
					Pkgmccy.spCalcExchAmt(tToUHCurrency,
										  tFBC,
										  NVL(EachRec.SourceId, tSourceID),
										  tSettlementAmt,
										  TRUE,
										  Eachrec.TransactionDate,
										  ipDate,
										  'E',
										  vKeyString,
										  'SYSTEM',
										  opnumExchangeRate,
										  tToUHSettlementAmt,
										  opnumEuroEquivalent,
										  opstrRateType,
										  opstrBuySRCSerialNo,
										  opstrSellSRCSerialNo,
										  opstrDerivedSerialNo,
										  tErrorCode,
										  tErrorNumber,
										  tErrorDescription,
										  tErrorProc);
					IF tErrorCode <> 'I-SUCCESS' THEN
						--Prathish@AFS - Temp Fix - Start
						--RAISE tUserException;
						tUHSettlementAmt := NULL;
						--Prathish@AFS - Temp Fix - End
						--Tarun@HSBC UAT/447 Changes 28-Sep-2018 Start
						spInsertEODErrorLogTbl(EachRec.TransactionNumber,
								   EachRec.UnitholderID || EachRec.FundID,
								   tErrorCode,
								   tErrorNumber,
								   tErrorDescription,
								   ipDate,
								   ipDate,
								   'spPopulateTxnCompont_H_Custom',
								   'UserID');
								   
						tErrorCode := 'I-SUCCESS';
						RAISE tFetchNext;
						--Tarun@HSBC UAT/447 Changes 28-Sep-2018 End
					END IF;
				END IF;
				dbg('After Calculating ToUHSettlement Currency');
				dbg('tToUHSettlementAmt=' || tToUHSettlementAmt);
			END IF;
			--Vasuki@AFS On 04/Oct/2004 End
		
			tOfferPrice := 0;
			tBidPrice   := 0;
			--Vasuki@AFS On 16/Nov/2004 Start
			tFromDeclaredNAV  := 0;
			tToDeclaredNAV	:= 0;
			tSwitchInBidPrice := 0;
			--Vasuki@AFS On 16/Nov/2004 End
		
			--Prathish@AFS-LIVE5.10/110 - 14-Jun-2005 - Start
			tFundCapital := 0;
			--Prathish@AFS-LIVE5.10/110 - 14-Jun-2005 - End
		
			FOR EachPrice IN c_FundPrice(EachRec.FundID, EachRec.PriceDate)
			LOOP
				tDeclaredNAV := EachPrice.DeclaredNAV;
				--Vasuki@AFS On 16/Nov/2004 Start
				tFromDeclaredNAV := tDeclaredNAV;
				--Vasuki@AFS On 16/Nov/2004 End
				tAmountInFBC := tDeclaredNAV * EachRec.UnitsConfirmed;
				spCmnRound(tAmountInFBC,
						   tRoundingMethodForFBC,
						   tNoOfDecimalsForFBC,
						   NULL,
						   tErrorCode,
						   tErrorDescription,
						   tErrorNumber,
						   tErrorProc,
						   tAmountInFBC);
				tFundCapital := tAmountInFBC;
				tOfferPrice  := tDeclaredNAV;
				tBidPrice	:= tDeclaredNAV;
			END LOOP;
			--Maruthi@HSBC FCIS 6.5 PROD/2315 Starts on 23-FEB-2010
			IF EachRec.RefType = 'LD' AND EachRec.TransactionType = '03' THEN
				BEGIN
					SELECT LIQUIDATIONPRICEPERLOT
					  INTO tDeclaredNAV
					  FROM CORPORATEACTIONSMASTERTBL
					 WHERE ACTIONTYPE = 'L'
					   AND AUTH_STAT = 'A'
					   AND FUNDID = EachRec.FundID
					   AND SerialNo = (SELECT MAX(Serialno)
										 FROM CORPORATEACTIONSMASTERTBL
										WHERE ACTIONTYPE = 'L'
										  AND AUTH_STAT = 'A'
										  AND FUNDID = EachRec.FundID);
				EXCEPTION
					WHEN OTHERS THEN
						dbg('tDeclaredNAV ' || tDeclaredNAV);
				END;
				tFromDeclaredNAV := tDeclaredNAV;
				tAmountInFBC	 := tDeclaredNAV * EachRec.UnitsConfirmed;
				spCmnRound(tAmountInFBC,
						   tRoundingMethodForFBC,
						   tNoOfDecimalsForFBC,
						   NULL,
						   tErrorCode,
						   tErrorDescription,
						   tErrorNumber,
						   tErrorProc,
						   tAmountInFBC);
				tFundCapital := tAmountInFBC;
				tOfferPrice  := tDeclaredNAV;
				tBidPrice	:= tDeclaredNAV;
			END IF;
			--Maruthi@HSBC FCIS 6.5 PROD/2315  Ends on 23-FEB-2010
			--Prathish@AFS - CR44 - 11-Mar-2005 - Start
			dbg('EachRec.TransactionType ' || EachRec.TransactionType);
			dbg('EachRec.TransactionSubType ' || EachRec.TransactionSubType);
			dbg('EachRec.UHAccountType ' || EachRec.UHAccountType);
		
			--Prathish@AFS-LIVE5.10/311 - 29-Dec-2005 - changed the UHAccountType from TR to FM
			IF EachRec.TransactionType = '03' AND EachRec.TransactionSubType = 'M' AND EachRec.UHAccountType = 'FM' THEN
				IF SUBSTR(EachRec.ReferenceNumber, 1, 2) = '02' THEN
					BEGIN
						SELECT DISTINCT PriceDate INTO tRefDate FROM UHBalLedgerTbl WHERE TransactionNumber = EachRec.ReferenceNumber;
					EXCEPTION
						WHEN OTHERS THEN
							tErrorCode		:= 'E-SQLERR';
							tErrorDescription := SUBSTR(SQLERRM, 1, 255);
							tErrorNumber	  := 20054;
							spInsertEODErrorLogTbl(EachRec.TransactionNumber,
												   EachRec.UnitholderID || EachRec.FundID,
												   tErrorCode,
												   tErrorNumber,
												   tErrorDescription,
												   ipDate,
												   ipDate,
												   'spPopulateTxnComponents',
												   'UserID');
							RAISE tFetchNext;
					END;
				
					BEGIN
						SELECT DeclaredNAV
						  INTO tRefNAV
						  FROM FundPriceHdrTbl
						 WHERE FundID = EachRec.FundID
						   AND EffectiveDate = tRefDate;
					EXCEPTION
						WHEN OTHERS THEN
							tErrorCode		:= 'E-SQLERR';
							tErrorDescription := SUBSTR(SQLERRM, 1, 255);
							tErrorNumber	  := 20054;
							spInsertEODErrorLogTbl(EachRec.TransactionNumber,
												   EachRec.UnitholderID || EachRec.FundID,
												   tErrorCode,
												   tErrorNumber,
												   tErrorDescription,
												   ipDate,
												   ipDate,
												   'spPopulateTxnComponents',
												   'UserID');
							RAISE tFetchNext;
					END;
				
					tAmountInFBC := tRefNAV * EachRec.UnitsConfirmed;
					spCmnRound(tAmountInFBC,
							   tRoundingMethodForFBC,
							   tNoOfDecimalsForFBC,
							   NULL,
							   tErrorCode,
							   tErrorDescription,
							   tErrorNumber,
							   tErrorProc,
							   tAmountInFBC);
					tFMProfitOrLoss := tAmountInFBC - tFundCapital;
				
					dbg('tFMProfitOrLoss 03' || tFMProfitOrLoss);
				
				END IF;
				--Prathish@AFS-LIVE5.10/311 - 29-Dec-2005 - changed the UHAccountType from TR to FM
			ELSIF EachRec.TransactionType = '02' AND EachRec.TransactionSubType = 'M' AND EachRec.UHAccountType = 'FM' THEN
				IF SUBSTR(EachRec.ReferenceNumber, 1, 2) = '03' THEN
					BEGIN
						SELECT DISTINCT PriceDate INTO tRefDate FROM UHBalLedgerTbl WHERE TransactionNumber = EachRec.ReferenceNumber;
					EXCEPTION
						WHEN OTHERS THEN
							tErrorCode		:= 'E-SQLERR';
							tErrorDescription := SUBSTR(SQLERRM, 1, 255);
							tErrorNumber	  := 20054;
							spInsertEODErrorLogTbl(EachRec.TransactionNumber,
												   EachRec.UnitholderID || EachRec.FundID,
												   tErrorCode,
												   tErrorNumber,
												   tErrorDescription,
												   ipDate,
												   ipDate,
												   'spPopulateTxnComponents',
												   'UserID');
							RAISE tFetchNext;
					END;
				
					BEGIN
						SELECT DeclaredNAV
						  INTO tRefNAV
						  FROM FundPriceHdrTbl
						 WHERE FundID = EachRec.FundID
						   AND EffectiveDate = tRefDate;
					EXCEPTION
						WHEN OTHERS THEN
							tErrorCode		:= 'E-SQLERR';
							tErrorDescription := SUBSTR(SQLERRM, 1, 255);
							tErrorNumber	  := 20054;
							spInsertEODErrorLogTbl(EachRec.TransactionNumber,
												   EachRec.UnitholderID || EachRec.FundID,
												   tErrorCode,
												   tErrorNumber,
												   tErrorDescription,
												   ipDate,
												   ipDate,
												   'spPopulateTxnComponents',
												   'UserID');
							RAISE tFetchNext;
					END;
				
					tAmountInFBC := tRefNAV * EachRec.UnitsConfirmed;
					spCmnRound(tAmountInFBC,
							   tRoundingMethodForFBC,
							   tNoOfDecimalsForFBC,
							   NULL,
							   tErrorCode,
							   tErrorDescription,
							   tErrorNumber,
							   tErrorProc,
							   tAmountInFBC);
					tFMProfitOrLoss := tFundCapital - tAmountInFBC;
					dbg('tFMProfitOrLoss 02' || tFMProfitOrLoss);
				END IF;
			END IF;
			--Prathish@AFS - CR44 - 11-Mar-2005 - End
		
			tTotalFeeAmount		:= 0;
			tTotalFeePercent	   := 0;
			tTotalIncentiveAmount  := 0;
			tTotalIncentivePercent := 0;
		
			tAMCComm			:= 0;
			tAMCCommPercent	 := 0;
			tAMCDiscount		:= 0;
			tAMCDiscountPercent := 0;
		
			tAgentComm			:= 0;
			tTotalAgentComm	   := 0;
			tAgentCommPercent	 := 0;
			tAgentDiscount		:= 0;
			tAgentDiscountPercent := 0;
		
			tUnitsRounding := 0;
			tPriceRounding := 0;
			tShareCapital  := 0;
			tSharePremium  := 0;
		
			tTransactionFee := 0; --Prathish@AFS - 09-Aug-2004
		
			--Prathish@AFS - 20-Aug-2004 - Start
			tFELPercent		:= 0;
			tAgentSharing	  := 0;
			tTotalAgentSharing := 0;
			tPriceBasisLoad	:= NULL;
			--Prathish@AFS - 20-Aug-2004 - End
		
			tTransactionCharges := 0; --Prathish@AFS - 30-Mar-2005
			tPenalty			:= 0; --Prathish@AFS-LIVE5.10/106 - 24-Jun-2005
		
			--Ashok@AFS-LIVE5.10/344 on 15-Feb -2006 Start <<
			tIncome := 0;
			--Ashok@AFS-LIVE5.10/344 on 15-Feb -2006 End <<
			--Sudhakar@HSBC FSI Model Office Testing 17-Mar-2006 Start
			tCapitalCount := 0;
			tIncomeCount  := 0;
			--Sudhakar@HSBC FSI Model Office Testing 17-Mar-2006 End
			--Vazeem@HSBC FCIS6.2 UAT/100 On 12-May-2006 Start
			tFundComm		:= 0;
			tFundDiscount	:= 0;
			tFundCommPercent := 0;
			tFundDiscPercent := 0;
			tNetFundComm	 := 0;
			tFundAgentComm   := 0;
			--Vazeem@HSBC FCIS6.2 UAT/100 On 12-May-2006 End
			--Prathish@HSBC - Universe Upgrade FCIS 6.3 - 15-Sep-2006 - Start
			tEUSDPerUnit := 0;
			tEUSDRate	:= 0;
			tEUSDAmount  := 0;
			--Prathish@HSBC - Universe Upgrade FCIS 6.3 - 15-Sep-2006 - End
			--Sudhakar@HSBC FCIS6.5 UAT/1119 Start
			tAMCAgentLoad  := 0;
			tFundAgentLoad := 0;
			tUHAgentLoad   := 0;
			--Sudhakar@HSBC FCIS6.5 UAT/1119 End
			--Vazeem@HSBC FCIS6.5 UAT/1129 Start
			tTotalTransactionCharges := 0;
			--Vazeem@HSBC FCIS6.5 UAT/1129 End
			--Prathish@HSBC - Universe Upgrade FCIS 6.3 - 15-Sep-2006 - Start
			--Jayanti@HSBC FCIS6.5 CR462 - 23-Jul-2009 - Start
			tReturnValue		   := 0;
			tTotalAgentCommPercent := 0;
			tAMCAgentLoadPercent   := 0;
			tFundAgentLoadPercent  := 0;
			tUHAgentLoadPercent	:= 0;
			tFundAgentCommPercent  := 0;
			--Jayanti@HSBC FCIS6.5 CR462 - 23-Jul-2009 - end
		
			--Vasuki On 18/Sep/2009 For PROD\2133 Start
			tLoadBasisPercent := 0;
			--Vasuki On 18/Sep/2009 For PROD\2133 End
		
			--Vazeem@HSBC FCIS6.5 UAT/2178 20/10/2009 Start
			tblnSharingExists := FALSE;
			--Vazeem@HSBC FCIS6.5 UAT/2178 End
		
			--FOR EachLoad IN c_TxnLoad(tTransactionNumber, tFundID)
			FOR EachLoad IN c_TxnLoad(tTransactionNumber, tFundID, EachRec.TransactionType, EachRec.RefType, EachRec.TransactionDate)
			--Prathish@HSBC - Universe Upgrade FCIS 6.3 - 15-Sep-2006 - End
			LOOP
			
				--Vasuki On 18/Sep/2009 For PROD\2133 Start
				--This is to fix the bug of CR462 when in a loop
				tCDSCSlabCount := 0;
				tCDSCRate	  := 0;
				--Vasuki On 18/Sep/2009 For PROD\2133 End
			
				--Jayanti@HSBC FCIS6.5 CR462 - 23-Jul-2009 - Start
				Dbg('Load ID :: ' || EachLoad.LoadID);
				Dbg('Txn Date :: ' || EachRec.TransactionDate);
				BEGIN
					SELECT applyretvalon
					  INTO tApplyRetValon
					  FROM FundLoadTbl a
					 WHERE a.FundID = tFundID
					   AND a.LoadID = EachLoad.LoadID
					   AND a.TransactionType = EachRec.TransactionType
					   AND a.Reftype = EachRec.RefType
					   AND a.RuleEffectiveDate = (SELECT MAX(d.RuleEffectiveDate)
													FROM FundDemoGraphicsTbl d
												   WHERE d.FundID = a.FundID
													 AND d.RuleEffectiveDate <= EachRec.TransactionDate
													 AND d.AUTH_STAT = 'A')
					--AND a.AUTH_STAT  = 'A'
					And RowNum < 2
					;
				EXCEPTION
					WHEN NO_DATA_FOUND THEN
						tApplyRetValon := NULL;
				END;
			
				--Vasuki On 18/Sep/2009 For PROD\2133 Start
				--Added this code as the earlier code was not working for a transaction
				--with both Amount and Percentage based loads
				IF tTransactionNumber <> Nvl(tPrevTransactionnumber, '~') THEN
					tPrevTransactionnumber := tTransactionNumber;
				
					BEGIN
						SELECT DISTINCT c.AmountorPercentage
						  INTO vAmoutORPercent
						  FROM LoadHistoryTbl a, DerivedLoadTbl b, LoadTbl c
						 WHERE TransactionNumber = tTransactionNumber
						   AND FundID = tFundID
						   AND a.LoadID = b.ParentLoadID(+)
						   AND c.LoadID = a.LoadID
						   AND a.LoadID != '1000'
						   AND LoadAmount <> 0
						   AND NOT EXISTS (SELECT 1
								  FROM FundLoadTbl c
								 WHERE c.FundID = tFundID
								   AND c.LoadID = a.LoadID
								   AND c.RuleEffectiveDate = (SELECT MAX(RuleEffectiveDate)
																FROM FundDemoGraphicsTbl d
															   WHERE d.FundID = c.FundID
																 AND d.RuleEffectiveDate <= EachRec.TransactionDate
																 --Kiran Karar : J2EEUK Change : 6-July-2020 : Starts
																 --AND d.AUTH_STAT = 'A'
																 AND d.ONCE_AUTH ='Y' AND d.RECORD_STAT ='O'
																 --Kiran Karar : J2EEUK Change : 6-July-2020 : Ends
															   )
									  --AND c.AuthType = 'A'
								   AND c.TransactionType = EachRec.TransactionType
								   AND c.RefType = EachRec.RefType
								   AND c.ProcessingFreq = 'P');
					EXCEPTION
						--Jose@HSBC FCIS6.5 UAT/2662 Starst
						WHEN NO_DATA_FOUND THEN
							vAmoutORPercent := 'P';
							--Jose@HSBC FCIS6.5 UAT/2662 ends
						WHEN OTHERS THEN
							vAmoutORPercent := 'A';
					END;
				
					IF vAmoutORPercent = 'P' THEN
						tLoadBasisPercent := 1;
					END IF;
				
				END IF;
				--Vasuki On 18/Sep/2009 For PROD\2133 End
			
				--Vipul@HSBC/PROD/3737/QC8011/07-MAR-2012-Start
				spcmncheckclientctry('ASGRAMCCOMADDIN', tASGRAMCCOMADDIN, ipmoduleid);
				IF tASGRAMCCOMADDIN <> 0 THEN
					--Sandip@HSBC/UAT/3455/QC8011-Start
					tRetvalEqLoadAmt := 0;
					--Sandip@HSBC/UAT/3455/QC8011-End
				END IF;
				--Vipul@HSBC/PROD/3737/QC8011/07-MAR-2012-End
				IF (EachLoad.AmountorPercentage = 'P') THEN
					--Vasuki On 18/Sep/2009 For PROD\2133 Start
					--Commented this part
					--tLoadBasisPercent := 1;
					--Vasuki On 18/Sep/2009 For PROD\2133 End
					--In case of ageing load the load amount is same as the return value in loadhistorytbl
					IF EachLoad.ReturnValue = EachLoad.LoadAmount AND EachLoad.TransactionAmount <> 100 THEN
						tRetvalEqLoadAmt := 1;
					END IF;
				
					IF tApplyRetValon = 'S' THEN
						BEGIN
							--This query is to check wheather the redemption transaction has more than one link subscription transaction
							--and the link transactions fall in different period and having different CDSC Rate.
							SELECT COUNT(1), CDSCRate
							  INTO tCDSCSlabCount, tCDSCRate
							  FROM CDSCLoadHistoryTbl_Custom
							 WHERE Transactionnumber = tTransactionNumber
							 GROUP BY Transactionnumber, CDSCRate;
						EXCEPTION
							WHEN NO_DATA_FOUND THEN
								tCDSCSlabCount := 1;
							WHEN TOO_MANY_ROWS THEN
								tCDSCSlabCount := 2;
						END;
					
					END IF;
				END IF;
				--Jayanti@HSBC FCIS6.5 CR462 - 23-Jul-2009 - End;
				--Vazeem@HSBC FCIS6.2 UAT/100 On 12-May-2006 Start
				IF EachLoad.FromEntityType = 'U' AND EachLoad.ToEntityType = 'F' THEN
					tFundComm := tFundComm + EachLoad.LoadAmount;
					--Jayanti@HSBC FCIS6.5 CR462 - 23-Jul-2009 - Start
					IF tCDSCSlabCount = 1 THEN
						tFundCommPercent := tFundCommPercent + tCDSCRate;
					ELSE
						--Jayanti@HSBC FCIS6.5 CR462 - 23-Jul-2009 - End
						tFundCommPercent := tFundCommPercent + EachLoad.ReturnValue;
						--Jayanti@HSBC FCIS6.5 CR462 - 23-Jul-2009 - Start
					END IF;
					--Jayanti@HSBC FCIS6.5 CR462 - 23-Jul-2009 - End
				END IF;
				--Vazeem@HSBC FCIS6.2 UAT/100 On 12-May-2006 End
			
				--Prathish@AFS-LIVE5.10/106 - 24-Jun-2005 - Start
				IF EachLoad.FromEntityType = 'U' AND EachLoad.ToEntityType = 'F' AND EachRec.TransactionType = '02' THEN
					tTransactionCharges := tTransactionCharges + EachLoad.LoadAmount;
				ELSIF EachLoad.FromEntityType = 'U' AND EachLoad.ToEntityType = 'F' AND EachRec.TransactionType = '03' THEN
					tPenalty := tPenalty + EachLoad.LoadAmount;
					--IF EachLoad.FromEntityType = 'U' THEN
					--Vazeem@HSBC FCIS6.2 UAT/100 On 12-May-2006 Start
					--ELSIF EachLoad.FromEntityType = 'U' THEN
				ELSIF EachLoad.FromEntityType = 'U' AND EachLoad.ToEntityType = 'M' THEN
					--Vazeem@HSBC FCIS6.2 UAT/100 On 12-May-2006 End
					--Prathish@AFS-LIVE5.10/106 - 24-Jun-2005 - End
					tTotalFeeAmount := tTotalFeeAmount + EachLoad.LoadAmount;
					--Jayanti@HSBC FCIS6.5 CR462 - 23-Jul-2009 - Start
					IF tCDSCSlabCount = 1 THEN
						tTotalFeePercent := tTotalFeePercent + tCDSCRate;
					ELSE
						--Jayanti@HSBC FCIS6.5 CR462 - 23-Jul-2009 - end
						tTotalFeePercent := tTotalFeePercent + EachLoad.ReturnValue;
						--Jayanti@HSBC FCIS6.5 CR462 - 23-Jul-2009 - Start
					END IF;
					--Jayanti@HSBC FCIS6.5 CR462 - 23-Jul-2009 - End
				
					--Prathish@AFS - 09-Aug-2004 - Start
					IF EachLoad.TransactionFee = 1 THEN
						tTransactionFee := tTransactionFee + EachLoad.LoadAmount;
					ELSE
						tTransactionFee := tTransactionFee;
					END IF;
					--Prathish@AFS - 09-Aug-2004 - End
					--Vazeem@HSBC FCIS6.2 UAT/100 On 12-May-2006 Start
				ELSIF EachLoad.FromEntityType = 'F' AND EachLoad.ToEntityType = 'U' THEN
					tFundDiscount := tFundDiscount + EachLoad.LoadAmount;
					--Jayanti@HSBC FCIS6.5 CR462 - 23-Jul-2009 - Start
					IF tCDSCSlabCount = 1 THEN
						tFundDiscPercent := tFundDiscPercent + tCDSCRate;
					ELSE
						--Jayanti@HSBC FCIS6.5 CR462 - 23-Jul-2009 - end
						tFundDiscPercent := tFundDiscPercent + EachLoad.ReturnValue;
						--Jayanti@HSBC FCIS6.5 CR462 - 23-Jul-2009 - Start
					END IF;
					--Jayanti@HSBC FCIS6.5 CR462 - 23-Jul-2009 - end
				ELSIF EachLoad.FromEntityType = 'M' AND EachLoad.ToEntityType = 'U' THEN
					--Vazeem@HSBC FCIS6.2 UAT/100 On 12-May-2006 End
					tTotalIncentiveAmount := tTotalIncentiveAmount + EachLoad.LoadAmount;
					--Jayanti@HSBC FCIS6.5 CR462 - 23-Jul-2009 - Start
					IF tCDSCSlabCount = 1 THEN
						tTotalIncentivePercent := tTotalIncentivePercent + tCDSCRate;
					ELSE
						--Jayanti@HSBC FCIS6.5 CR462 - 23-Jul-2009 - end
						tTotalIncentivePercent := tTotalIncentivePercent + EachLoad.ReturnValue;
						--Jayanti@HSBC FCIS6.5 CR462 - 23-Jul-2009 - Start
					END IF;
					--Jayanti@HSBC FCIS6.5 CR462 - 23-Jul-2009 - end
					--Sudhakar@HSBC FCIS6.5 UAT/1119 Start
				ELSIF EachLoad.FromEntityType = 'M' AND EachLoad.ToEntityType = 'A' THEN
					tAMCAgentLoad := tAMCAgentLoad + EachLoad.LoadAmount;
					--Jayanti@HSBC FCIS6.5 CR462 - 16-Jul-2009 - Start
					IF tCDSCSlabCount = 1 THEN
						tAMCAgentLoadPercent := tAMCAgentLoadPercent + tCDSCRate;
					ELSE
						tAMCAgentLoadPercent := tAMCAgentLoadPercent + EachLoad.ReturnValue;
					END IF;
					--Jayanti@HSBC FCIS6.5 CR462 - 16-Jul-2009 - End
				ELSIF EachLoad.FromEntityType = 'F' AND EachLoad.ToEntityType = 'A' THEN
					tFundAgentLoad := tFundAgentLoad + EachLoad.LoadAmount;
					--Jayanti@HSBC FCIS6.5 CR462 - 16-Jul-2009 - Start
					IF tCDSCSlabCount = 1 THEN
						tFundAgentLoadPercent := tFundAgentLoadPercent + tCDSCRate;
					ELSE
						tFundAgentLoadPercent := tFundAgentLoadPercent + EachLoad.ReturnValue;
					END IF;
					--Jayanti@HSBC FCIS6.5 CR462 - 16-Jul-2009 - End
				ELSIF EachLoad.FromEntityType = 'U' AND EachLoad.ToEntityType = 'A' THEN
					tUHAgentLoad := tUHAgentLoad + EachLoad.LoadAmount;
					--Jayanti@HSBC FCIS6.5 CR462 - 16-Jul-2009 - Start
					IF tCDSCSlabCount = 1 THEN
						tUHAgentLoadPercent := tUHAgentLoadPercent + tCDSCRate;
					ELSE
						tUHAgentLoadPercent := tUHAgentLoadPercent + EachLoad.ReturnValue;
					END IF;
					--Jayanti@HSBC FCIS6.5 CR462 - 16-Jul-2009 - End
				
					--Sudhakar@HSBC FCIS6.5 UAT/1119 End
				END IF;
			END LOOP;
		
			--Sudhakar@HSBC FCIS6.5 UAT/1119 Start
			--Getting EUSD fees
			IF EachRec.TransactionType = '03' OR EachRec.TransactionType = '04' THEN
				FOR EachLoad IN c_EUSDLoad(tTransactionNumber, tFundID, EachRec.TransactionType, EachRec.RefType, EachRec.TransactionDate)
				LOOP
					tEUSDRate   := tEUSDRate + EachLoad.ReturnValue;
					tEUSDAmount := tEUSDAmount + EachLoad.LoadAmount;
				END LOOP;
			END IF;
			--Sudhakar@HSBC FCIS6.5 UAT/1119 End
		
			FOR EachLoad IN c_TxnDerivedLoad(tTransactionNumber, tFundID)
			LOOP
				--Jayanti@HSBC FCIS6.5 CR462 - 17-Jul-2009 - Start
				IF c_DerivedLoad%ISOPEN THEN
					CLOSE c_DerivedLoad;
				END IF;
				OPEN c_DerivedLoad(EachLoad.LoadID, EachLoad.ParentLoadID);
				FETCH c_DerivedLoad
					INTO tSharing;
				CLOSE c_DerivedLoad;
				dbg('tSharing ' || tSharing);
				IF tCDSCSlabCount = 1 THEN
					tReturnValue := tCDSCRate;
				ELSE
					IF tSharing = 100 AND tLoadBasisPercent = 1 THEN
						--If derived load is for a single entity then the return value from loadhistorytbl will be taken
						--else the calculation will continue as before
						SELECT a.ReturnValue
						  INTO tReturnValue
						  FROM LoadHistoryTbl a
						 WHERE a.LoadID = EachLoad.ParentLoadID
						   AND a.TransactionNumber = tTransactionNumber
						   AND a.FundID = tFundID;
					END IF;
				END IF;
				--Jayanti@HSBC FCIS6.5 CR462 - 17-Jul-2009 - End
				--Prathish@AFS - 29-Nov-2004 - Start
				--Vazeem@HSBC FCIS6.5 PROD/1193 Rolled back fixes by Prathish@AFS
				IF EachLoad.FromEntityType = 'M' AND EachLoad.ToEntityType = 'A' THEN
					--IF (EachLoad.FromEntityType = 'M' OR EachLoad.FromEntityType = 'A') AND EachLoad.ToEntityType = 'A' THEN
					--Prathish@AFS - 29-Nov-2004 - End
					tAgentComm := tAgentComm + EachLoad.LoadAmount;
					--tAgentCommPercent := tAgentCommPercent + EachLoad.ReturnValue;
					--Jayanti@HSBC FCIS6.5 CR462 - 17-Jul-2009 - Start
					IF tSharing = 100 AND tLoadBasisPercent = 1 AND EachLoad.LoadAmount != 0 THEN
						tAgentCommPercent  := tReturnValue;
						tTotalAgentSharing := tSharing;
					ELSE
						--Jayanti@HSBC FCIS6.5 CR462 - 17-Jul-2009 - End
						IF EachLoad.LoadAmount != 0 THEN
							--Vazeem@HSBC FCIS6.5 UAT/2178 20/10/2009 Start
							tblnSharingExists := TRUE;
							--Vazeem@HSBC FCIS6.5 UAT/2178 End
							--Vasuki On 18/Sep/2009 For PROD\2133 Start
							--tAgentCommPercent := tAgentCommPercent + ROUND((EachLoad.LoadAmount/tSettlementAmt) * 100,2);
							IF EachRec.TransactionType = '03' THEN
								tAgentCommPercent := tAgentCommPercent + ROUND((EachLoad.LoadAmount / tGrossAmt) * 100, 2);
							ELSE
								tAgentCommPercent := tAgentCommPercent + ROUND((EachLoad.LoadAmount / tSettlementAmt) * 100, 2);
							END IF;
							--Vasuki On 18/Sep/2009 For PROD\2133 End
						
							--Prathish@AFS-LIVE5.10/311 - 22-Dec-2005 - Start
							IF c_DerivedLoad%ISOPEN THEN
								CLOSE c_DerivedLoad;
							END IF;
							OPEN c_DerivedLoad(EachLoad.LoadID, EachLoad.ParentLoadID);
							FETCH c_DerivedLoad
								INTO tAgentSharing;
							CLOSE c_DerivedLoad;
							dbg('tAgentSharing ' || tAgentSharing);
							tTotalAgentSharing := tTotalAgentSharing + tAgentSharing;
							dbg('EachLoad.LoadID ' || EachLoad.LoadID);
							dbg('EachLoad.ParentLoadID ' || EachLoad.ParentLoadID);
							dbg('tTotalAgentSharing ' || tTotalAgentSharing);
							--Prathish@AFS-LIVE5.10/311 - 22-Dec-2005 - End
						END IF;
						--Jayanti@HSBC FCIS6.5 CR462 - 17-Jul-2009 - Start
					END IF;
					--Jayanti@HSBC FCIS6.5 CR462 - 17-Jul-2009 - End
					--Prathish@AFS - 20-Aug-2004 - End
					--Vazeem@HSBC FCIS6.2 UAT/100 On 12-May-2006 Start
				ELSIF EachLoad.FromEntityType = 'F' AND EachLoad.ToEntityType = 'A' THEN
					tFundAgentComm := tFundAgentComm + EachLoad.LoadAmount;
					--Vazeem@HSBC FCIS6.2 UAT/100 On 12-May-2006 End
					--Jayanti@HSBC FCIS6.5 CR462 - 17-Jul-2009 - Start
					IF tSharing = 100 AND tLoadBasisPercent = 1 THEN
						tFundAgentCommPercent := tReturnValue;
					ELSE
						--Vazeem@HSBC FCIS6.5 UAT/2178 20/10/2009 Start
						IF EachLoad.LoadAmount != 0 THEN
							tblnSharingExists := TRUE;
						END IF;
						--Vazeem@HSBC FCIS6.5 UAT/2178 End
					END IF;
					--Jayanti@HSBC FCIS6.5 CR462 - 17-Jul-2009 - End
				
				ELSIF EachLoad.FromEntityType = 'U' AND EachLoad.ToEntityType = 'A' THEN
					tAgentDiscount := tAgentDiscount + EachLoad.LoadAmount;
					--Jayanti@HSBC FCIS6.5 CR462 - 17-Jul-2009 - Start
					IF tSharing = 100 AND tLoadBasisPercent = 1 AND EachLoad.LoadAmount != 0 THEN
						tAgentDiscountPercent := tReturnValue;
					ELSE
						--Jayanti@HSBC FCIS6.5 CR462 - 17-Jul-2009 - End
						--tAgentDiscountPercent := tAgentDiscountPercent + EachLoad.ReturnValue;
						IF EachLoad.LoadAmount != 0 THEN
							--Vazeem@HSBC FCIS6.5 UAT/2178 20/10/2009 Start
							tblnSharingExists := TRUE;
							--Vazeem@HSBC FCIS6.5 UAT/2178 End
							--Vasuki On 18/Sep/2009 For PROD\2133 Start
							--tAgentDiscountPercent := tAgentDiscountPercent + ROUND((EachLoad.LoadAmount/tSettlementAmt) * 100,2);   --Prathish@AFS - 20-Aug-2004
							IF EachRec.TransactionType = '03' THEN
								tAgentDiscountPercent := tAgentDiscountPercent + ROUND((EachLoad.LoadAmount / tGrossAmt) * 100, 2);
							ELSE
								tAgentDiscountPercent := tAgentDiscountPercent + ROUND((EachLoad.LoadAmount / tSettlementAmt) * 100, 2); --Prathish@AFS - 20-Aug-2004
							END IF;
							--Vasuki On 18/Sep/2009 For PROD\2133 End
						END IF;
						--Jayanti@HSBC FCIS6.5 CR462 - 17-Jul-2009 - Start
					END IF;
					--Jayanti@HSBC FCIS6.5 CR462 - 17-Jul-2009 - End
				END IF;
			END LOOP;
		
			--Sudhakar@HSBC FCIS6.5 UAT/1119 Start
			--tAMCComm := tTotalFeeAmount - tAgentComm;
			--Formula:Total Recieved by AMC - AMC shared with agent in derived load - AMC paid to agent in load
			tAMCComm := tTotalFeeAmount - tAgentComm - tAMCAgentLoad;
			--Sudhakar@HSBC FCIS6.5 UAT/1119 End
		
			--Vazeem@HSBC FCIS6.5 UAT/1129 Start
			--Vazeem@HSBC FCIS6.5 UAT/2049 (AFS do not want FundComm to be included in Total Fee)
			IF tAFSSpecific = 0 THEN
				tTotalTransactionCharges := tTotalFeeAmount + tFundComm + tUHAgentLoad;
			ELSE
				tTotalTransactionCharges := tTotalFeeAmount + tUHAgentLoad;
			END IF;
			--Vazeem@HSBC FCIS6.5 UAT/1129 End
		
			tAMCDiscount := tTotalIncentiveAmount - tAgentDiscount;
			--Vazeem@HSBC FCIS6.2 UAT/100 On 12-May-2006 Start
			--Sudhakar@HSBC FCIS6.5 UAT/1119 Start
			--tFundComm := tFundComm - tFundAgentComm;
			--Formula:Fund Recieved - Fund shared with agent in derived load - Fund paid to agent in load
			tFundComm := tFundComm - tFundAgentComm - tFundAgentLoad;
			--Sudhakar@HSBC FCIS6.5 UAT/1119 End
			tNetFundComm := tFundComm - tFundDiscount;
			--Vazeem@HSBC FCIS6.2 UAT/100 On 12-May-2006 End
		
			tNetAMCComm := tAMCComm - tAMCDiscount;
			--Sudhakar@HSBC FCIS6.5 UAT/1119 Start
			--Formula:AMC shred to agent in DL + Fund shared to agent in DL + AMC paid to agent in Load + Fund paid to agent in Load + UH paid to agent in Load - Discount Absorbed by Agent in DL
			--tNetAgentComm := tAgentComm + tFundAgentComm - tAgentDiscount;
			tNetAgentComm := tAgentComm + tFundAgentComm + tAMCAgentLoad + tFundAgentLoad + tUHAgentLoad - tAgentDiscount;
			--Sudhakar@HSBC FCIS6.5 UAT/1119 End
			--Vazeem@HSBC FCIS6.5 UAT/1165 Start
			tTotalAgentComm := tAgentComm + tFundAgentComm + tAMCAgentLoad + tFundAgentLoad + tUHAgentLoad;
			--Vazeem@HSBC FCIS6.5 UAT/1165 End
			--Jayanti@HSBC FCIS6.5 CR462 - 17-Jul-2009 - Start
			tTotalAgentCommPercent := tAgentCommPercent + tFundAgentCommPercent + tAMCAgentLoadPercent + tFundAgentLoadPercent + tUHAgentLoadPercent;
			--Jayanti@HSBC FCIS6.5 CR462 - 17-Jul-2009 - End
			IF tSettlementBasedOn = 'G' THEN
				tPaidOrReceived := tSettlementAmt;
			ELSE
				--Prathish@AFS - 30-Nov-2004 - Start
				--tPaidOrReceived := tSettlementAmt - tAgentComm;
				tPaidOrReceived := tSettlementAmt - tNetAgentComm;
				--Prathish@AFS - 30-Nov-2004 - End
			END IF;
		
			--Jayanti@HSBC FCIS6.5 CR462 - 24-Jul-2009 - Start
			--Vasuki On 18/Sep/2009 For PROD\2133 Start
			--IF (tLoadBasisPercent = 1 AND NVL(tSharing,100) = 100) AND tRetvalEqLoadAmt <> 1 AND  NVL(tCDSCSlabCount,1) = 1 THEN
			--Vazeem@HSBC FCIS6.5 UAT/2178 20/10/2009 Start
			--IF (tLoadBasisPercent = 1 AND NVL(tSharing,100) = 100) AND tRetvalEqLoadAmt <> 1 AND  (NVL(tCDSCSlabCount,1) = 1 OR tCDSCSlabCount = 0) THEN
			IF (tLoadBasisPercent = 1 AND NOT tBlnSharingExists) AND tRetvalEqLoadAmt <> 1 AND (NVL(tCDSCSlabCount, 1) = 1 OR tCDSCSlabCount = 0) THEN
				--Vazeem@HSBC FCIS6.5 UAT/2178 End
				--Vasuki On 18/Sep/2009 For PROD\2133 End
				tAMCCommPercent	 := (tTotalFeePercent - tAgentCommPercent - tAMCAgentLoadPercent);
				tAMCDiscountPercent := (tTotalIncentivePercent - tAgentDiscountPercent);
			END IF;
			--Jayanti@HSBC FCIS6.5 CR462 - 24-Jul-2009 - End
		
			dbg('tTotalFeeAmount ' || tTotalFeeAmount);
			dbg('tAgentComm ' || tAgentComm);
			dbg('tAMCComm ' || tAMCComm);
			dbg('tNetAMCComm ' || tNetAMCComm);
			dbg('tNetAgentComm ' || tNetAgentComm);
			dbg('tFundCapital ' || tFundCapital);
			dbg('tFundComm ' || tFundComm);
			dbg('tFundDiscount ' || tFundDiscount);
			dbg('tNetFundComm ' || tNetFundComm);
			dbg('tAMCCommPercent ' || tAMCCommPercent);
		
			IF EachRec.TransactionType = '01' OR EachRec.TransactionType = '02' THEN
				tPriceRoundingComp := tSubPriceRoundingComp;
			ELSE
				tPriceRoundingComp := tRedPriceRoundingComp;
			END IF;
		
			--Prathish@AFS - 09-Aug-2004 - Start
			tFEL			:= 0;
			tOfferCompValue := 0;
			tTotalDiscount  := 0;
			--Prathish@AFS - 09-Aug-2004 - End
		
			--Vasuki@AFS On 16/Nov/2004 Start
			--This fix is to take care of selected Txn Prices basis while entering txns
			/***
			Need to understand the need to below code from Vasuki....- Prathish 02-Dec-2004 17:30
			   If EachRec.FromFundPriceBasis Is Not Null Then
				  If EachRec.Transactiontype In ('01','02') Then
					 tOfferComp := EachRec.FromFundPriceBasis;
				  ElsIf EachRec.Transactiontype In ('03','04') Then
					 tBidComp  := EachRec.FromFundPriceBasis;
				  End If;
			   End If;
			
			   If EachRec.Transactiontype = '04' Then
				  If EachRec.ToFundPriceBasis Is Not Null Then
					 tSwitchInComp := EachRec.ToFundPriceBasis;
				  End If;
			   End If;
			***/
			--Vasuki@AFS On 16/Nov/2004 End
		
			FOR EachComp IN c_FundComponents(EachRec.FundID, EachRec.PriceDate)
			LOOP
			
				--Prathish@AFS - 09-Aug-2004 - Start
				IF EachComp.ComponentID = tOfferComp THEN
					tAmountInFBC := (EachComp.ComponentValue - tDeclaredNAV) * EachRec.UnitsConfirmed;
				
					spCmnRound(tAmountInFBC,
							   tRoundingMethodForFBC,
							   tNoOfDecimalsForFBC,
							   NULL,
							   tErrorCode,
							   tErrorDescription,
							   tErrorNumber,
							   tErrorProc,
							   tAmountInFBC);
				
					tFEL := tAmountInFBC;
				END IF;
				--Prathish@AFS - 09-Aug-2004 - End
			
				tAmountInFBC := EachComp.ComponentValue * EachRec.UnitsConfirmed;
			
				--Sudhakar@HSBC FCIS UAT6.2/149  on 03-Jul-2006 Start
				tRoundingSign := NULL;
				IF EachComp.ComponentID = tPriceRoundingComp THEN
					IF tAmountInFBC < 0 THEN
						tRoundingSign := '-';
					END IF;
				END IF;
				--Sudhakar@HSBC FCIS UAT6.2/149  on 03-Jul-2006 End
			
				spCmnRound(tAmountInFBC,
						   tRoundingMethodForFBC,
						   tNoOfDecimalsForFBC,
						   NULL,
						   tErrorCode,
						   tErrorDescription,
						   tErrorNumber,
						   tErrorProc,
						   tAmountInFBC);
			
				IF EachComp.ComponentID = tPriceRoundingComp THEN
					tPriceRounding := tAmountInFBC;
					--Sudhakar@HSBC FCIS UAT6.2/149  on 03-Jul-2006 Start
					--Some times spCmnRound will return positive value for small -ve values.
					--The fix is to retain negetive sign for the output value
					IF NVL(tRoundingSign, '+') = '-' AND tPriceRounding >= 0 THEN
						tPriceRounding := (-1) * tPriceRounding;
					END IF;
					--Sudhakar@HSBC FCIS UAT6.2/149  on 03-Jul-2006 End
				
					--Ashok@AFS-LIVE5.10/344 on 15-Feb -2006 Start <<
					--ELSIF EachComp.ComponentID = 'SHARECAP' THEN
				ELSIF EachComp.ComponentID IN ('SHARECAP', 'CAPITAL') THEN
					--Ashok@AFS-LIVE5.10/344 on 15-Feb -2006 End <<
					tShareCapital := tAmountInFBC;
					--Sudhakar@HSBC FSI Model Office Testing 17-Mar-2006 Start
					tCapitalCount := 1;
					--Sudhakar@HSBC FSI Model Office Testing 17-Mar-2006 End
				ELSIF EachComp.ComponentID = 'SHAREPREM' THEN
					tSharePremium := tAmountInFBC;
				ELSIF EachComp.ComponentID = tOfferComp THEN
					--Prathish@AFS - 09-Aug-2004 - Start
					tOfferCompValue := tAmountInFBC;
					--Prathish@AFS - 09-Aug-2004 - End
					tOfferPrice := EachComp.ComponentValue;
				ELSIF EachComp.ComponentID = tBidComp THEN
					tBidPrice := EachComp.ComponentValue;
					--Ashok@AFS-LIVE5.10/344 on 15-Feb -2006 Start <<
				ELSIF EachComp.ComponentID = 'INCOME' THEN
					tIncome := tAmountInFBC;
					--Ashok@AFS-LIVE5.10/344 on 15-Feb -2006 End <<
					--Sudhakar@HSBC FSI Model Office Testing 17-Mar-2006 Start
					tIncomeCount := 1;
					--Sudhakar@HSBC FSI Model Office Testing 17-Mar-2006 End
					--Prathish@HSBC - Universe Upgrade FCIS 6.3 - 15-Sep-2006 - Start
				ELSIF EachComp.ComponentID = tEUSDComp THEN
					tEUSDPerUnit := EachComp.ComponentValue;
					--Prathish@HSBC - Universe Upgrade FCIS 6.3 - 15-Sep-2006 - End
				END IF;
			END LOOP;
			--Maruthi@HSBC FCIS 6.5 PROD/2315 Starts on 23-FEB-2010
			IF EachRec.RefType = 'LD' AND EachRec.TransactionType = '03' THEN
				BEGIN
					SELECT LIQUIDATIONPRICEPERLOT
					  INTO tDeclaredNAV
					  FROM CORPORATEACTIONSMASTERTBL
					 WHERE ACTIONTYPE = 'L'
					   AND AUTH_STAT = 'A'
					   AND FUNDID = EachRec.FundID
					   AND SerialNo = (SELECT MAX(Serialno)
										 FROM CORPORATEACTIONSMASTERTBL
										WHERE ACTIONTYPE = 'L'
										  AND AUTH_STAT = 'A'
										  AND FUNDID = EachRec.FundID);
				EXCEPTION
					WHEN OTHERS THEN
						dbg('tDeclaredNAV ' || tDeclaredNAV);
				END;
				tOfferPrice := tDeclaredNAV;
				tBidPrice   := tDeclaredNAV;
			END IF;
			--Maruthi@HSBC FCIS 6.5 PROD/2315  Ends on 23-FEB-2010
			--Prathish@AFS - 09-Aug-2004 - Start
			IF EachRec.TransactionType = '01' OR EachRec.TransactionType = '02' AND NVL(tOfferCompValue, 0) != 0 THEN
				--Prathish@AFS - Added On 19-Aug-2004 - tOfferCompValue will be 0 for Single Pricing.
				tFEL		   := tFEL + tPriceRounding;
				tTotalDiscount := tOfferCompValue - tSettlementAmt;
			ELSE
				tFEL		   := 0;
				tTotalDiscount := 0;
			END IF;
		
			--Anil@HSBC-SGP Migraton on 24-Nov-2008  Start >>
			--Prathish@AFS-LIVE5.10/337 - 07-Feb-2006 - Start
			--IF NOT EachRec.FromFundPriceBasis = tOfferComp THEN
			IF NOT (EachRec.FromFundPriceBasis = tOfferComp OR EachRec.FromFundPriceBasis = tBidComp OR EachRec.FromFundPriceBasis = tSwitchInComp) THEN
				--Prathish@AFS-LIVE5.10/337 - 07-Feb-2006 - End
				--Anil@HSBC-SGP Migraton on 24-Nov-2008  End	 <<
				tPriceRounding := 0;
			END IF;
		
			tSettlementAmountInTxnCcy := 0;
			tAgentCommInTxnCcy		:= 0;
		
			--Prathish@AFS - CR61 - 27-Apr-2004 - Start
			--IF EachRec.TransactionType = '01' OR EachRec.TransactionType = '02' OR EachRec.TransactionType = '03' THEN
			IF EachRec.TransactionType = '01' OR EachRec.TransactionType = '02' THEN
				--Prathish@AFS - CR61 - 27-Apr-2004 - End
			
				-- Praveen UAT/4250 - Start
				-- For CoE Transactions, Exchange rate will always be 1
				-- tPaidOrReceived will have GrossAmtInFBCcy(in case of inflow)
				-- We are applying Ex Rate to convert GrossAmtInFBCcy(in case of inflow) into SettlementAmtTxnCcy
				-- SettleAmtTxn Ccy will mismatch for CoE Trades if Txn Ccy and FBC is different, since Ex Rate is always 1
				-- Hence assigning SettlementAmtInTxnCcy from constxntbl directly
				IF Nvl(EachRec.CoEApplied, 0) = 0 THEN
					-- Praveen UAT/4250 - Start
					tSettlementAmountInTxnCcy := EachRec.SettlementAmtInTxnCcy;
					tSettlementAmountInTxnCcy := (1 / EachRec.ExchangeRateApplied) * tPaidOrReceived; --Prathish@AFS - CR61 - 27-Apr-2004 - Added Inverse
				
					tAgentCommInTxnCcy := (1 / EachRec.ExchangeRateApplied) * tTotalAgentComm;
					-- Praveen UAT/4250 - Start
				END IF;
				IF Nvl(EachRec.CoEApplied, 0) <> 0 THEN
					tSettlementAmountInTxnCcy := EachRec.SettlementAmtInTxnCcy;
					tAgentCommInTxnCcy		:= tTotalAgentComm;
				END IF;
				-- Praveen UAT/4250 - End
			
				spCmnRound(tSettlementAmountInTxnCcy,
						   tRoundingMethodForTxn,
						   tNoOfDecimalsForTxn,
						   NULL,
						   tErrorCode,
						   tErrorDescription,
						   tErrorNumber,
						   tErrorProc,
						   tSettlementAmountInTxnCcy);
			
				spCmnRound(tAgentCommInTxnCcy,
						   tRoundingMethodForTxn,
						   tNoOfDecimalsForTxn,
						   NULL,
						   tErrorCode,
						   tErrorDescription,
						   tErrorNumber,
						   tErrorProc,
						   tAgentCommInTxnCcy);
				--Prathish@AFS - CR61 - 27-Apr-2004 - Start
			ELSIF EachRec.TransactionType = '03' THEN
				-- Praveen UAT/4250 - Start
				-- For CoE Transactions, Exchange rate will always be 1
				-- tPaidOrReceived will have NetAmtInFBCcy(in case of Outflow)
				-- We are applying Ex Rate to convert NetAmtInFBCcy(in case of Outflow) into SettlementAmtTxnCcy
				-- SettleAmtTxn Ccy will mismatch for CoE Trades if Txn Ccy and FBC is different, since Ex Rate is always 1
				-- Hence assigning SettlementAmtInTxnCcy from constxntbl directly
				IF Nvl(EachRec.CoEApplied, 0) = 0 THEN
					-- Praveen UAT/4250 - End
					tSettlementAmountInTxnCcy := EachRec.SettlementAmtInTxnCcy;
					tSettlementAmountInTxnCcy := EachRec.ExchangeRateApplied * tPaidOrReceived;
				
					tAgentCommInTxnCcy := EachRec.ExchangeRateApplied * tTotalAgentComm;
				
					-- Praveen UAT/4250 - Start
				END IF;
				IF Nvl(EachRec.CoEApplied, 0) <> 0 THEN
					tSettlementAmountInTxnCcy := EachRec.SettlementAmtInTxnCcy;
					tAgentCommInTxnCcy		:= tTotalAgentComm;
				END IF;
				-- Praveen UAT/4250 - End
			
				spCmnRound(tSettlementAmountInTxnCcy,
						   tRoundingMethodForTxn,
						   tNoOfDecimalsForTxn,
						   NULL,
						   tErrorCode,
						   tErrorDescription,
						   tErrorNumber,
						   tErrorProc,
						   tSettlementAmountInTxnCcy);
			
				spCmnRound(tAgentCommInTxnCcy,
						   tRoundingMethodForTxn,
						   tNoOfDecimalsForTxn,
						   NULL,
						   tErrorCode,
						   tErrorDescription,
						   tErrorNumber,
						   tErrorProc,
						   tAgentCommInTxnCcy);
				--Prathish@AFS - CR61 - 27-Apr-2004 - End
			END IF;
			--Prathish@AFS - 09-Aug-2004 - End
		
			IF EachRec.TransactionType = '01' OR EachRec.TransactionType = '02' THEN
				IF tStatus = 'R' THEN
					--Prathish@AFS-LIVE5.10/106 - 24-Jun-2005 - Start
					--tUnitsRounding := tNetAMCComm - tNetAgentComm - tPriceRounding;
					tUnitsRounding := tNetAMCComm - tNetAgentComm - tTransactionCharges - tPriceRounding;
					--Prathish@AFS-LIVE5.10/106 - 24-Jun-2005 - End
				ELSE
					--Prathish@AFS-LIVE5.10/106 - 24-Jun-2005 - Start
					--tUnitsRounding := tSettlementAmt - tFundCapital - tNetAMCComm - tNetAgentComm - tPriceRounding;
					--Sudhakar@HSBC FSI Model Office Testing 17-Mar-2006 Start
					--since NAV = CAPITAL + INCOME, there may be some rounding issue in Units * NAV calculation
					IF tCapitalCount = 1 AND tIncomeCount = 1 THEN
						--Vazeem@HSBC FCIS6.2 UAT/100 On 12-May-2006 Start
						--tUnitsRounding := tSettlementAmt - tShareCapital - tIncome - tNetAMCComm - tNetAgentComm - tTransactionCharges - tPriceRounding;
						tUnitsRounding := tSettlementAmt - tShareCapital - tIncome - tNetAMCComm - tNetFundComm - tNetAgentComm - tPriceRounding;
						--Vazeem@HSBC FCIS6.2 UAT/100 On 12-May-2006 End
					ELSE
						--Sudhakar@HSBC FSI Model Office Testing 17-Mar-2006 End
						--Vazeem@HSBC FCIS6.2 UAT/100 On 12-May-2006 Start
						--tUnitsRounding := tSettlementAmt - tFundCapital - tNetAMCComm - tNetAgentComm - tTransactionCharges - tPriceRounding;
						tUnitsRounding := tSettlementAmt - tFundCapital - tNetAMCComm - tNetFundComm - tNetAgentComm - tPriceRounding; --Vazeem@HSBC FCIS 6.5 UAT/1148 Added - NetFundComm
						--Vazeem@HSBC FCIS6.2 UAT/100 On 12-May-2006 End
					END IF;
					--Prathish@AFS-LIVE5.10/106 - 24-Jun-2005 - End
				END IF;
			ELSE
				IF tStatus = 'R' THEN
					--Prathish@AFS-LIVE5.10/106 - 24-Jun-2005 - Start
					--tUnitsRounding := tNetAgentComm - tFundCapital + tPriceRounding;
					--Sudhakar@HSBC FSI Model Office Testing 17-Mar-2006 Start
					--since NAV = CAPITAL + INCOME, there may be some rounding issue in Units * NAV calculation
					IF tCapitalCount = 1 AND tIncomeCount = 1 THEN
						tUnitsRounding := tNetAgentComm + tPenalty - tShareCapital - tIncome + tPriceRounding;
					ELSE
						--Sudhakar@HSBC FSI Model Office Testing 17-Mar-2006 End
						--Vazeem@HSBC FCIS6.2 UAT/100 On 12-May-2006 Start
						tUnitsRounding := tNetAgentComm + tPenalty - tFundCapital + tPriceRounding;
					END IF;
					--Prathish@AFS-LIVE5.10/106 - 24-Jun-2005 - End
				ELSE
					--Prathish@AFS-LIVE5.10/106 - 24-Jun-2005 - Start
					--tUnitsRounding := tSettlementAmt + tNetAMCComm + tNetAgentComm - tFundCapital + tPriceRounding;
					--Sudhakar@HSBC FSI Model Office Testing 17-Mar-2006 Start
					--since NAV = CAPITAL + INCOME, there may be some rounding issue in Units * NAV calculation
					--Units Round should be derived by taking the absolute value of Price Round (irrespective of sign)
					IF tCapitalCount = 1 AND tIncomeCount = 1 THEN
						--Vazeem@HSBC FCIS6.2 UAT/100 On 12-May-2006 Start
						--tUnitsRounding := tSettlementAmt + tNetAMCComm + tNetAgentComm + tPenalty - tShareCapital - tIncome + ABS(tPriceRounding);
						tUnitsRounding := tSettlementAmt + tNetAMCComm + tNetAgentComm + tNetFundComm - tShareCapital - tIncome + ABS(tPriceRounding);
						--Vazeem@HSBC FCIS6.2 UAT/100 On 12-May-2006 End
					ELSE
						--Sudhakar@HSBC FSI Model Office Testing 17-Mar-2006 End
						--Vazeem@HSBC FCIS6.2 UAT/100 On 12-May-2006 Start
						--tUnitsRounding := tSettlementAmt + tNetAMCComm + tNetAgentComm + tPenalty - tFundCapital + tPriceRounding;
						tUnitsRounding := tSettlementAmt + tNetAMCComm + tNetAgentComm + tNetFundComm - tFundCapital + ABS(tPriceRounding);
						--Vazeem@HSBC FCIS6.2 UAT/100 On 12-May-2006 End
					END IF;
					--Prathish@AFS-LIVE5.10/106 - 24-Jun-2005 - End
				END IF;
			END IF;
		
			--Prathish@AFS - 09-Aug-2004 - Start
			tCancellationTxnSettlementAmt := 0;
			tMarketAdjustment			 := 0;
			tCancellationTxnAMCComm	   := 0;
			tCancellationTxnAgentComm	 := 0;
		
			tCancellationTxnFee  := 0;
			tCancellationTxnDisc := 0;
		
			tCancellationTxnUnitsRnding := 0;
			tCancellationTxnPriceRnding := 0;
			tSubTxnSettlementAmt		:= 0;
		
			tCanxPrice := 0; --Prathish@AFS - BO#212 - 20-Apr-2005
		
			tCancellationTxnGain := 0; --Sudhakar@AFS-UAT5.10/59 on 03-May-2005
		
			IF EachRec.TransactionType = '03' AND EachRec.RefType = 'CL' THEN
				BEGIN
					--Harish@UAT/989 Changes 13-MAY-20 Starts
					Dbg('OFSHK EachRec.TransactionType: '||EachRec.TransactionType);
					Dbg('OFSHK EachRec.RefType: '||EachRec.RefType);
					BEGIN	
					--Harish@UAT/989 Changes 13-MAY-20 Ends
					SELECT TransactionNumber, NVL(SettlementAmount, 0), NVL(MarketAdjustment, 0)
					  INTO tCancellationTxnNumber, tCancellationTxnSettlementAmt, tMarketAdjustment
					  FROM TransactionCancellationTbl
					 WHERE LinkCancelTxnNo = EachRec.TransactionNumber
					   AND AUTH_STAT = 'A'
					   AND Status = 'G';
					--Harish@UAT/989 Changes 13-MAY-20 Starts
					EXCEPTION
						WHEN NO_DATA_FOUND THEN
							DBG('OFSHK In NO_DATA_FOUND EXCEPTION. Failed to get data from TransactionCancellationTbl');
							Dbg(DBMS_UTILITY.FORMAT_ERROR_BACKTRACE);
							Dbg(DBMS_UTILITY.FORMAT_ERROR_STACK);						
						WHEN OTHERS THEN
							DBG('OFSHK In OTHERS EXCEPTION. Failed to get data from TransactionCancellationTbl');
							Dbg(DBMS_UTILITY.FORMAT_ERROR_BACKTRACE);
							Dbg(DBMS_UTILITY.FORMAT_ERROR_STACK);
					END;	
					--Harish@UAT/989 Changes 13-MAY-20 Ends					   
				
					IF EachRec.Maker_ID = 'MIGRATION' THEN
						--Harish@UAT/989 Changes 13-MAY-20 Starts
						BEGIN	
						--Harish@UAT/989 Changes 13-MAY-20 Ends					
						SELECT TotalFeeAmount,
							   TotalIncentiveAmount,
							   AMCComm,
							   AgentComm
							   --Prathish@AFS-UAT5.10/55 - 27-Apr-2004 - Start
							   --Sudhakar@AFS- Commented since the requirement is reverted back to old logic
							  ,
							   NetAMCComm,
							   NetAgentComm,
							   UnitRounding,
							   PriceRounding
							   --, NetAMCComm, NetAgentComm, -1 * UnitRounding, PriceRounding
							   --Prathish@AFS-UAT5.10/55 - 27-Apr-2004 - End
							  ,
							   NVL(SettlementAmount, 0),
							   FundCapital,
							   Units,
							   AMCDiscount,
							   AgentDiscount,
							   B.UnitPrice --Prathish@AFS - BO#212 - 20-Apr-2005
							  ,
							   A.Transactioncharges --Vasuki@AFS-LIVE5.10/303(CR82) On 28/Feb/2006-Anil@HSBC-SGP Migraton on 24-Nov-2008
						  INTO tCancellationTxnFee,
							   tCancellationTxnDisc,
							   tCancellationTxnAMCComm,
							   tCancellationTxnAgentComm,
							   tCancellationTxnNetAMCComm,
							   tCancellationTxnNetAgentComm,
							   tCancellationTxnUnitsRnding,
							   tCancellationTxnPriceRnding,
							   tSubTxnSettlementAmt,
							   tCancellationFundCapital,
							   tSubscribedUnits,
							   tCancellationTxnAMCDisc,
							   tCancellationTxnAgentDisc,
							   tSubsUnitPrice --Prathish@AFS - BO#212 - 20-Apr-2005
							  ,
							   tCanellationTxncharges --Vasuki@AFS-LIVE5.10/303(CR82) On 28/Feb/2006-Anil@HSBC-SGP Migraton on 24-Nov-2008
						--Prathish@AFS - BO#212 - 20-Apr-2005 - Start
						--FROM TxnComponentsTbl_custom
						--WHERE TransactionNumber = tCancellationTxnNumber;
						  FROM TxnComponentsTbl_custom A, AllocationTbl B
						 WHERE A.TransactionNumber = tCancellationTxnNumber
						   AND B.TransactionNumber = tCancellationTxnNumber;
						--Harish@UAT/989 Changes 13-MAY-20 Starts
						EXCEPTION
							WHEN NO_DATA_FOUND THEN
								DBG('OFSHK In NO_DATA_FOUND EXCEPTION. Failed to get data from TxnComponentsTbl_custom/AllocationTbl');
								Dbg(DBMS_UTILITY.FORMAT_ERROR_BACKTRACE);
								Dbg(DBMS_UTILITY.FORMAT_ERROR_STACK);						
							WHEN OTHERS THEN
								DBG('OFSHK In OTHERS EXCEPTION. Failed to get data from TxnComponentsTbl_custom/AllocationTbl');
								Dbg(DBMS_UTILITY.FORMAT_ERROR_BACKTRACE);
								Dbg(DBMS_UTILITY.FORMAT_ERROR_STACK);
						END;	
						--Harish@UAT/989 Changes 13-MAY-20 Ends							   
					ELSE
						--Harish@UAT/989 Changes 13-MAY-20 Starts
						BEGIN	
						--Harish@UAT/989 Changes 13-MAY-20 Ends						
						SELECT TotalFeeAmount,
							   TotalIncentiveAmount,
							   AMCComm,
							   AgentComm
							   --Prathish@AFS-UAT5.10/55 - 27-Apr-2004 - Start
							   --Sudhakar@AFS- Commented since the requirement is reverted back to old logic
							  ,
							   NetAMCComm,
							   NetAgentComm,
							   UnitRounding,
							   PriceRounding
							   --, NetAMCComm, NetAgentComm, -1 * UnitRounding, PriceRounding
							   --Prathish@AFS-UAT5.10/55 - 27-Apr-2004 - End
							  ,
							   NVL(SettlementAmount, 0),
							   FundCapital,
							   Units,
							   AMCDiscount,
							   AgentDiscount,
							   SettlementBasis,
							   B.UnitPrice --Prathish@AFS - BO#212 - 20-Apr-2005
							  ,
							   A.Transactioncharges --Vasuki@AFS-LIVE5.10/303(CR82) On 28/Feb/2006-Anil@HSBC-SGP Migraton on 24-Nov-2008
						  INTO tCancellationTxnFee,
							   tCancellationTxnDisc,
							   tCancellationTxnAMCComm,
							   tCancellationTxnAgentComm,
							   tCancellationTxnNetAMCComm,
							   tCancellationTxnNetAgentComm,
							   tCancellationTxnUnitsRnding,
							   tCancellationTxnPriceRnding,
							   tSubTxnSettlementAmt,
							   tCancellationFundCapital,
							   tSubscribedUnits,
							   tCancellationTxnAMCDisc,
							   tCancellationTxnAgentDisc,
							   tSettlementBasedOn,
							   tSubsUnitPrice --Prathish@AFS - BO#212 - 20-Apr-2005
							  ,
							   tCanellationTxncharges --Vasuki@AFS-LIVE5.10/303(CR82) On 28/Feb/2006-Anil@HSBC-SGP Migraton on 24-Nov-2008
						--Prathish@AFS - BO#212 - 20-Apr-2005 - Start
						--FROM TxnComponentsTbl
						--WHERE TransactionNumber = tCancellationTxnNumber;
						  FROM TxnComponentsTbl_custom A, AllocationTbl B
						 WHERE A.TransactionNumber = tCancellationTxnNumber
						   AND B.TransactionNumber = tCancellationTxnNumber;
						--Harish@UAT/989 Changes 13-MAY-20 Starts
						EXCEPTION
							WHEN NO_DATA_FOUND THEN
								DBG('OFSHK In NO_DATA_FOUND EXCEPTION. Failed to get data from TxnComponentsTbl_custom/AllocationTbl.');
								Dbg(DBMS_UTILITY.FORMAT_ERROR_BACKTRACE);
								Dbg(DBMS_UTILITY.FORMAT_ERROR_STACK);						
							WHEN OTHERS THEN
								DBG('OFSHK In OTHERS EXCEPTION. Failed to get data from TxnComponentsTbl_custom/AllocationTbl.');
								Dbg(DBMS_UTILITY.FORMAT_ERROR_BACKTRACE);
								Dbg(DBMS_UTILITY.FORMAT_ERROR_STACK);
						END;	
						--Harish@UAT/989 Changes 13-MAY-20 Ends							   
					END IF;
				
					IF tSubsUnitPrice > EachRec.UnitPrice THEN
						tCanxPrice := EachRec.UnitPrice;
					ELSE
						tCanxPrice := tSubsUnitPrice;
					END IF;
					--Prathish@AFS - BO#212 - 20-Apr-2005 - End
				
					dbg(' tCancellationTxnUnitsRnding' || tCancellationTxnUnitsRnding);
				
					--Sudhakar@AFS-UAT5.5/632 on 20-Dec-2004 Start
					--Since Unit and Price rounding is not part of tCancellationTxnSettlementAmt
					tUnitsRounding := tUnitsRounding + tCancellationTxnUnitsRnding;
					tPriceRounding := tPriceRounding + tCancellationTxnPriceRnding;
					--tCancellationTxnSettlementAmt := tCancellationTxnSettlementAmt + tCancellationTxnUnitsRnding + tCancellationTxnPriceRnding;
				
					--Prathish@AFS - CR43 - 03-Jan-2004 - Start
					--tCancellationTxnSettlementAmt := tSettlementAmt + tCancellationTxnFee -  tCancellationTxnDisc + tCancellationTxnUnitsRnding + tCancellationTxnPriceRnding;
				
					tCancellationFundCapital  := tCancellationFundCapital * (EachRec.UnitsConfirmed / tSubscribedUnits);
					tCancellationTxnFee	   := tCancellationTxnFee * (EachRec.UnitsConfirmed / tSubscribedUnits);
					tCancellationTxnDisc	  := tCancellationTxnDisc * (EachRec.UnitsConfirmed / tSubscribedUnits);
					tCancellationTxnAMCComm   := tCancellationTxnAMCComm * (EachRec.UnitsConfirmed / tSubscribedUnits);
					tCancellationTxnAgentComm := tCancellationTxnAgentComm * (EachRec.UnitsConfirmed / tSubscribedUnits);
				
					tCancellationTxnNetAMCComm   := tCancellationTxnNetAMCComm * (EachRec.UnitsConfirmed / tSubscribedUnits);
					tCancellationTxnNetAgentComm := tCancellationTxnNetAgentComm * (EachRec.UnitsConfirmed / tSubscribedUnits);
					tCancellationTxnUnitsRnding  := tCancellationTxnUnitsRnding * (EachRec.UnitsConfirmed / tSubscribedUnits);
					tCancellationTxnPriceRnding  := tCancellationTxnPriceRnding * (EachRec.UnitsConfirmed / tSubscribedUnits);
				
					tCancellationTxnAMCDisc   := tCancellationTxnAMCDisc * (EachRec.UnitsConfirmed / tSubscribedUnits);
					tCancellationTxnAgentDisc := tCancellationTxnAgentDisc * (EachRec.UnitsConfirmed / tSubscribedUnits);
				
					--Sudhakar@AFS-UAT5.10/59 on 03-May-2005 Start
					tSubTxnSettlementAmt := tSubTxnSettlementAmt * (EachRec.UnitsConfirmed / tSubscribedUnits);
					--Sudhakar@AFS-UAT5.10/59 on 03-May-2005 End
				
					--Anil@HSBC-SGP Migraton on 24-Nov-2008	Start >>
					--Vasuki@AFS-LIVE5.10/303(CR82) On 28/Feb/2006 Start
					tCanellationTxncharges := tCanellationTxncharges * (EachRec.UnitsConfirmed / tSubscribedUnits);
					--Vasuki@AFS-LIVE5.10/303(CR82) On 28/Feb/2006 End
					--Anil@HSBC-SGP Migraton on 24-Nov-2008	End	 <<
				
					dbg(' tCanellationTxncharges' || tCanellationTxncharges);
				
					IF EachRec.UnitsConfirmed != tSubscribedUnits THEN
						--Sudhakar@AFS-UAT5.10/78 on 14-May-2005 Start
						--spCmnRound CALL is removed and ROUND/TRUNC method is introduced for all below component values
						IF tRoundingMethodForFBC = 'R' THEN
							tCancellationFundCapital	 := ROUND(tCancellationFundCapital, tNoOfDecimalsForFBC);
							tCancellationTxnFee		  := ROUND(tCancellationTxnFee, tNoOfDecimalsForFBC);
							tCancellationTxnDisc		 := ROUND(tCancellationTxnDisc, tNoOfDecimalsForFBC);
							tCancellationTxnAMCComm	  := ROUND(tCancellationTxnAMCComm, tNoOfDecimalsForFBC);
							tCancellationTxnAgentComm	:= ROUND(tCancellationTxnAgentComm, tNoOfDecimalsForFBC);
							tCancellationTxnNetAMCComm   := ROUND(tCancellationTxnNetAMCComm, tNoOfDecimalsForFBC);
							tCancellationTxnNetAgentComm := ROUND(tCancellationTxnNetAgentComm, tNoOfDecimalsForFBC);
							tCancellationTxnUnitsRnding  := ROUND(tCancellationTxnUnitsRnding, tNoOfDecimalsForFBC);
							tCancellationTxnPriceRnding  := ROUND(tCancellationTxnPriceRnding, tNoOfDecimalsForFBC);
							tCancellationTxnAMCDisc	  := ROUND(tCancellationTxnAMCDisc, tNoOfDecimalsForFBC);
							tCancellationTxnAgentDisc	:= ROUND(tCancellationTxnAgentDisc, tNoOfDecimalsForFBC);
							tSubTxnSettlementAmt		 := ROUND(tSubTxnSettlementAmt, tNoOfDecimalsForFBC);
							tCanellationTxncharges	   := ROUND(tCanellationTxncharges, tNoOfDecimalsForFBC); --Vasuki@AFS-LIVE5.10/303(CR82) On 28/Feb/2006-Anil@HSBC-SGP Migraton on 24-Nov-2008
						
							dbg(' tCanellationTxncharges11' || tCanellationTxncharges);
						
						ELSIF tRoundingMethodForFBC = 'T' THEN
							tCancellationFundCapital	 := TRUNC(tCancellationFundCapital, tNoOfDecimalsForFBC);
							tCancellationTxnFee		  := TRUNC(tCancellationTxnFee, tNoOfDecimalsForFBC);
							tCancellationTxnDisc		 := TRUNC(tCancellationTxnDisc, tNoOfDecimalsForFBC);
							tCancellationTxnAMCComm	  := TRUNC(tCancellationTxnAMCComm, tNoOfDecimalsForFBC);
							tCancellationTxnAgentComm	:= TRUNC(tCancellationTxnAgentComm, tNoOfDecimalsForFBC);
							tCancellationTxnNetAMCComm   := TRUNC(tCancellationTxnNetAMCComm, tNoOfDecimalsForFBC);
							tCancellationTxnNetAgentComm := TRUNC(tCancellationTxnNetAgentComm, tNoOfDecimalsForFBC);
							tCancellationTxnUnitsRnding  := TRUNC(tCancellationTxnUnitsRnding, tNoOfDecimalsForFBC);
							tCancellationTxnPriceRnding  := TRUNC(tCancellationTxnPriceRnding, tNoOfDecimalsForFBC);
							tCancellationTxnAMCDisc	  := TRUNC(tCancellationTxnAMCDisc, tNoOfDecimalsForFBC);
							tCancellationTxnAgentDisc	:= TRUNC(tCancellationTxnAgentDisc, tNoOfDecimalsForFBC);
							tSubTxnSettlementAmt		 := TRUNC(tSubTxnSettlementAmt, tNoOfDecimalsForFBC);
							tCanellationTxncharges	   := TRUNC(tCanellationTxncharges, tNoOfDecimalsForFBC); --Vasuki@AFS-LIVE5.10/303(CR82) On 28/Feb/2006-Anil@HSBC-SGP Migraton on 24-Nov-2008
							dbg(' tCanellationTxncharges22' || tCanellationTxncharges);
						END IF;
						--Sudhakar@AFS-UAT5.10/59 on 03-May-2005 Start
						/*
						spCmnRound(tSubTxnSettlementAmt , tRoundingMethodForFBC
										, tNoOfDecimalsForFBC, NULL
										, tErrorCode
										, tErrorDescription
										, tErrorNumber
										, tErrorProc
										, tSubTxnSettlementAmt);
						*/
						--Sudhakar@AFS-UAT5.10/59 on 03-May-2005 End
						--Sudhakar@AFS-UAT5.10/78 on 14-May-2005 End
					END IF;
				
					tCancellationTxnSettlementAmt := tFundCapital + tCancellationTxnFee - tCancellationTxnDisc + tCancellationTxnUnitsRnding +
													 tCancellationTxnPriceRnding;
				
					--Sudhakar@AFS-UAT5.10/59 on 03-May-2005 Start
					/*
					IF EachRec.UnitsConfirmed = tSubscribedUnits THEN
						tMarketAdjustment := tSubTxnSettlementAmt - tCancellationTxnSettlementAmt;
					   If tCancellationTxnSettlementAmt > tSubTxnSettlementAmt Then
							tCancellationTxnSettlementAmt := tSubTxnSettlementAmt;
						End if;
					ELSE
					*/
					--tMarketAdjustment := tCancellationFundCapital - tFundCapital;
					tMarketAdjustment := tSubTxnSettlementAmt - tCancellationTxnSettlementAmt;
					--Anil@HSBC-SGP Migraton on 24-Nov-2008 Start   >>
					--Vasuki@AFS-LIVE5.10/303(CR82) On 28/Feb/2006 Start
					--tMarketAdjustment	   := tSubTxnSettlementAmt - tCancellationTxnSettlementAmt;
					--Maruthi@HSBC-SGP Migration/ITR/46 End on 02-Dec-2008	>>
					--Cancellation charges are already added in the totalfeeamount for the cancel transaction number
					--tMarketAdjustment	   := tSubTxnSettlementAmt - (tCancellationTxnSettlementAmt + tCanellationTxncharges);
					tMarketAdjustment := tSubTxnSettlementAmt - (tCancellationTxnSettlementAmt);
					--Maruthi@HSBC-SGP Migration/ITR/46 End on 02-Dec-2008	<<
				
					dbg(' tMarketAdjustment' || tMarketAdjustment);
				
					--Vasuki@AFS-LIVE5.10/303(CR82) On 28/Feb/2006 End
					--FCIS_14.6.0.0.0$HSBCHKA_R8.2 :: GLOBALTA -18416 :: Rajesh Subbaiah :: 22-Nov-2022 :: Starts
					--tCancellationTxnGain := tCancellationFundCapital - tFundCapital;
					--Sudhakar@AFS-UAT5.10/59 on 03-May-2005 End
					Dbg('EachRec.UnitPrice : ' || EachRec.UnitPrice );
					Dbg('tSubsUnitPrice : ' || tSubsUnitPrice );
					Dbg('EachRec.UnitsConfirmed : ' || EachRec.UnitsConfirmed );
					tCancellationTxnGain := (tSubsUnitPrice - EachRec.UnitPrice ) * EachRec.UnitsConfirmed;
					Dbg('BEFORE Rounding - tCancellationTxnGain : ' || tCancellationTxnGain );
					spCmnRound(tcancellationtxngain,
							   tRoundingMethodForFBC,
							   tNoOfDecimalsForFBC,
							   NULL,
							   tErrorCode,
							   tErrorDescription,
							   tErrorNumber,
							   tErrorProc,
							   tCancellationTxnGain);
							   
					Dbg('AFTER Rounding - tCancellationTxnGain : ' || tCancellationTxnGain );
					--FCIS_14.6.0.0.0$HSBCHKA_R8.2 :: GLOBALTA -18416 :: Rajesh Subbaiah :: 22-Nov-2022 :: Ends
					IF tFundCapital > tCancellationFundCapital THEN
						--Sudhakar@AFS-UAT5.10/78 on 14-May-2005 Start
						--tCancellationTxnSettlementAmt := tCancellationFundCapital + tCancellationTxnFee -  tCancellationTxnDisc + tCancellationTxnUnitsRnding + tCancellationTxnPriceRnding;
						--Anil@HSBC-SGP Migraton on 24-Nov-2008  Start >>
						--Vasuki@AFS-LIVE5.10/303(CR82) On 28/Feb/2006 Start
						--tCancellationTxnSettlementAmt := tCancellationFundCapital + tCancellationTxnNetAMCComm + tCancellationTxnUnitsRnding + tCancellationTxnPriceRnding;
						tCancellationTxnSettlementAmt := tCancellationFundCapital + tCancellationTxnNetAMCComm + tCancellationTxnUnitsRnding +
														 tCancellationTxnPriceRnding + tCanellationTxncharges;
						--Vasuki@AFS-LIVE5.10/303(CR82) On 28/Feb/2006 End
						--Sudhakar@AFS-UAT5.10/78 on 14-May-2005 End
						--Anil@HSBC-SGP Migraton on 24-Nov-2008  End	 <<
					ELSE
						--Sudhakar@AFS-UAT5.10/78 on 14-May-2005 Start
						--tCancellationTxnSettlementAmt := tFundCapital + tCancellationTxnFee -  tCancellationTxnDisc + tCancellationTxnUnitsRnding + tCancellationTxnPriceRnding;
						--Anil@HSBC-SGP Migraton on 24-Nov-2008  Start >>
						--Vasuki@AFS-LIVE5.10/303(CR82) On 28/Feb/2006 Start
						--tCancellationTxnSettlementAmt := tFundCapital + tCancellationTxnNetAMCComm + tCancellationTxnUnitsRnding + tCancellationTxnPriceRnding;
						tCancellationTxnSettlementAmt := tFundCapital + tCancellationTxnNetAMCComm + tCancellationTxnUnitsRnding +
														 tCancellationTxnPriceRnding + tCanellationTxncharges;
						--Vasuki@AFS-LIVE5.10/303(CR82) On 28/Feb/2006 End
						--Sudhakar@AFS-UAT5.10/78 on 14-May-2005 End
						--Anil@HSBC-SGP Migraton on 24-Nov-2008   End   <<
					END IF;
					--END IF;
				
					IF tSettlementBasedOn = 'G' THEN
						tCancellationTxnSettlementAmt := tCancellationTxnSettlementAmt + tCancellationTxnNetAgentComm;
					END IF;
				
					--Sudhakar@AFS-UAT5.10/78 on 14-May-2005 Start
					--Requirement is to add differential rounding value to CancellationTxnSettlementAmt
					tDebitSum  := 0;
					tCreditSum := 0;
					IF EachRec.UnitsConfirmed != tSubscribedUnits THEN
						IF NVL(tCancellationTxnGain, 0) < 0 THEN
							tDebitSum := tCancellationTxnSettlementAmt + (-1) * tCancellationTxnGain;
						ELSE
							tDebitSum := tCancellationTxnSettlementAmt;
						END IF;
						IF tSettlementBasedOn = 'G' THEN
							tCreditSum := tFundCapital + tCancellationTxnNetAMCComm + tCancellationTxnUnitsRnding + tCancellationTxnPriceRnding +
										  tCancellationTxnNetAgentComm;
						ELSE
							tCreditSum := tFundCapital + tCancellationTxnNetAMCComm + tCancellationTxnUnitsRnding + tCancellationTxnPriceRnding;
						END IF;
					
						IF ABS(tDebitSum - tCreditSum) < 1 THEN
							tCancellationTxnSettlementAmt := tCancellationTxnSettlementAmt + (tDebitSum - tCreditSum);
						END IF;
					END IF;
					--Sudhakar@AFS-UAT5.10/78 on 14-May-2005 End
				
					tTotalFeeAmount	   := tCancellationTxnFee;
					tTotalIncentiveAmount := tCancellationTxnDisc;
					tAMCComm			  := tCancellationTxnAMCComm;
					tAgentComm			:= tCancellationTxnAgentComm;
				
					tNetAMCComm	:= tCancellationTxnNetAMCComm;
					tNetAgentComm  := tCancellationTxnNetAgentComm;
					tUnitsRounding := tCancellationTxnUnitsRnding;
					tPriceRounding := tCancellationTxnPriceRnding;
				
					tAMCDiscount   := tCancellationTxnAMCDisc;
					tAgentDiscount := tCancellationTxnAgentDisc;
					--Prathish@AFS - CR43 - 03-Jan-2004 - End
					--Sudhakar@AFS-UAT5.5/632 on 20-Dec-2004 End
				
					--Prathish@AFS-LIVE5.7/708 - 01-Mar-2005 - Start
					tSettlementAmountInTxnCcy := tCancellationTxnSettlementAmt * EachRec.ExchangeRateApplied;
					spCmnRound(tSettlementAmountInTxnCcy,
							   tRoundingMethodForTxn,
							   tNoOfDecimalsForTxn,
							   NULL,
							   tErrorCode,
							   tErrorDescription,
							   tErrorNumber,
							   tErrorProc,
							   tSettlementAmountInTxnCcy);
					--Prathish@AFS-LIVE5.7/708 - 01-Mar-2005 - End
				
					--Vasuki@AFS-LIVE5.10/303(CR82) On 28/Feb/2006 Start
					tTransactionCharges := tCanellationTxncharges;
					--Vasuki@AFS-LIVE5.10/303(CR82) On 28/Feb/2006 End
					dbg('tTransactionCharges' || tTransactionCharges);
				
				EXCEPTION
					WHEN OTHERS THEN
						spInsertResultTbl('E-NOTFOUND',
										  'TransactionCancellationTbl/TxnComponentsTbl_custom',
										  'Not a valid CancellationTxn',
										  'spPopulateTxnComponents',
										  ipKeyString,
										  '20054');
						dbg(SQLERRM);
						tErrorCode := 'I-FAIL';
						--tErrorDescription := SUBSTR(sqlerrm,1,255);
						tErrorDescription := 'TransactionCancellationTbl/txncomponentstbl_custom ';
						RAISE tUserException;
				END;
			END IF;
			--Prathish@AFS - 09-Aug-2004 - End
		
			tTransactionNumber	:= EachRec.TransactionNumber;
			tTransactionDate	  := EachRec.TransactionDate;
			tPriceDate			:= EachRec.PriceDate;
			tFundID			   := EachRec.FundID;
			tTransactionCurrency  := EachRec.TransactionCurrency;
			tOldTransactionNumber := EachRec.OldTransactionNumber;
		
			--Prathish@AFS - 22-Jul-2004 - Start
			tToTotalFeeAmount		:= 0;
			tToTotalFeePercent	   := 0;
			tToTotalIncentiveAmount  := 0;
			tToTotalIncentivePercent := 0;
		
			tToAMCComm			:= 0;
			tToAMCCommPercent	 := 0;
			tToAMCDiscount		:= 0;
			tToAMCDiscountPercent := 0;
		
			tToAgentComm			:= 0;
			tToAgentCommPercent	 := 0;
			tToAgentDiscount		:= 0;
			tToAgentDiscountPercent := 0;
		
			tToAgentSharing	  := 0;
			tToTotalAgentSharing := 0;
		
			tToFundCapital := 0;
		
			dbg('EachRec.TransactionType' || EachRec.TransactionType);
		
			IF EachRec.TransactionType = '04' THEN
			
				tToSettlementAmt := EachRec.SwitchToAmount;
				tToOfferPrice	:= 0;
				FOR EachPrice IN c_FundPrice(EachRec.ToFundID, EachRec.ToPriceDate)
				LOOP
					tDeclaredNAV := EachPrice.DeclaredNAV;
					--Vasuki@AFS On 16/Nov/2004 Start
					tToDeclaredNAV := tDeclaredNAV;
					--Vasuki@AFS On 16/Nov/2004 End
					tToOfferPrice := tDeclaredNAV;
					tAmountInFBC  := tDeclaredNAV * EachRec.ConfirmedUnits;
					spCmnRound(tAmountInFBC,
							   tRoundingMethodForFBC,
							   tNoOfDecimalsForFBC,
							   NULL,
							   tErrorCode,
							   tErrorDescription,
							   tErrorNumber,
							   tErrorProc,
							   tAmountInFBC);
					tToFundCapital := tAmountInFBC;
				END LOOP;
			
				--Prathish@HSBC - Universe Upgrade FCIS 6.3 - 15-Sep-2006 - Start
				--FOR EachLoad IN c_TxnLoad(tTransactionNumber, EachRec.ToFundID)
				FOR EachLoad IN c_TxnLoad(tTransactionNumber, EachRec.ToFundID, '54', '54', EachRec.TransactionDate)
				--Prathish@HSBC - Universe Upgrade FCIS 6.3 - 15-Sep-2006 - End
				LOOP
				
					--Vasuki On 18/Sep/2009 For PROD\2133 Start
					IF tTransactionNumber <> Nvl(tPrevToTransactionnumber, '~') THEN
						tPrevToTransactionnumber := tTransactionNumber;
					
						BEGIN
							SELECT DISTINCT c.AmountorPercentage
							  INTO vAmoutORPercent
							  FROM LoadHistoryTbl a, DerivedLoadTbl b, LoadTbl c
							 WHERE TransactionNumber = tTransactionNumber
							   AND FundID = EachRec.ToFundID
							   AND a.LoadID = b.ParentLoadID(+)
							   AND c.LoadID = a.LoadID
							   AND a.LoadID != '1000'
							   AND LoadAmount <> 0
							   AND NOT EXISTS (SELECT 1
									  FROM FundLoadTbl c
									 WHERE c.FundID = EachRec.ToFundID
									   AND c.LoadID = a.LoadID
									   AND c.RuleEffectiveDate = (SELECT MAX(RuleEffectiveDate)
																	FROM FundDemoGraphicsTbl d
																   WHERE d.FundID = c.FundID
																	 AND d.RuleEffectiveDate <= EachRec.TransactionDate
																	 --Kiran Karar : J2EEUK Change : 6-July-2020 : Starts
																	 --AND d.AUTH_STAT = 'A'
																	 AND d.ONCE_AUTH ='Y' AND d.RECORD_STAT ='O'
																	 --Kiran Karar : J2EEUK Change : 6-July-2020 : Ends
																	)
										  --AND c.AuthType = 'A'
									   AND c.TransactionType = '54'
									   AND c.RefType = '54'
									   AND c.ProcessingFreq = 'P');
						EXCEPTION
							WHEN OTHERS THEN
								vAmoutORPercent := 'A';
						END;
					
						IF vAmoutORPercent = 'P' THEN
							tLoadBasisPercent := 1;
						END IF;
					
					END IF;
					--Vasuki On 18/Sep/2009 For PROD\2133 End
				
					IF EachLoad.FromEntityType = 'U' THEN
						tToTotalFeeAmount  := tToTotalFeeAmount + EachLoad.LoadAmount;
						tToTotalFeePercent := tToTotalFeePercent + EachLoad.ReturnValue;
						--Prathish@AFS - 20-Aug-2004 - Start
						IF EachLoad.TransactionFee = 1 THEN
							tToTransactionFee := tToTransactionFee + EachLoad.LoadAmount;
						END IF;
						--Prathish@AFS - 20-Aug-2004 - End
					ELSIF EachLoad.ToEntityType = 'U' THEN
						tToTotalIncentiveAmount  := tToTotalIncentiveAmount + EachLoad.LoadAmount;
						tToTotalIncentivePercent := tToTotalIncentivePercent + EachLoad.ReturnValue;
						--Prathish@AFS - 30-Mar-2005 - Start
					ELSIF EachLoad.FromEntityType = 'M' AND EachLoad.ToEntityType = 'F' THEN
						tTransactionCharges := tTransactionCharges + EachLoad.LoadAmount;
						--Prathish@AFS - 30-Mar-2005 - End
					END IF;
				END LOOP;
			
				FOR EachLoad IN c_TxnDerivedLoad(tTransactionNumber, EachRec.ToFundID)
				LOOP
					--Jayanti@HSBC FCIS6.5 CR462 - 20-Jul-2009 - Start
					IF c_DerivedLoad%ISOPEN THEN
						CLOSE c_DerivedLoad;
					END IF;
					OPEN c_DerivedLoad(EachLoad.LoadID, EachLoad.ParentLoadID);
					FETCH c_DerivedLoad
						INTO tToSharing;
					CLOSE c_DerivedLoad;
					dbg('tToSharing ' || tToSharing);
					--Harish@UAT/989 Changes 13-MAY-20 Starts
					BEGIN
					--Harish@UAT/989 Changes 13-MAY-20 Ends
					SELECT a.ReturnValue
					  INTO tToReturnValue
					  FROM LoadHistoryTbl a
					 WHERE a.LoadID = EachLoad.ParentLoadID
					   AND a.TransactionNumber = tTransactionNumber
					   AND a.FundID = tFundID;
					--Harish@UAT/989 Changes 13-MAY-20 Starts
					EXCEPTION
						WHEN NO_DATA_FOUND THEN
							DBG('OFSHK In NO_DATA_FOUND EXCEPTION. Failed to get data from LoadHistoryTbl');
							Dbg(DBMS_UTILITY.FORMAT_ERROR_BACKTRACE);
							Dbg(DBMS_UTILITY.FORMAT_ERROR_STACK);						
						WHEN OTHERS THEN
							DBG('OFSHK In OTHERS EXCEPTION. Failed to get data from LoadHistoryTbl');
							Dbg(DBMS_UTILITY.FORMAT_ERROR_BACKTRACE);
							Dbg(DBMS_UTILITY.FORMAT_ERROR_STACK);
					END;	
					--Harish@UAT/989 Changes 13-MAY-20 Ends						   
					--Jayanti@HSBC FCIS6.5 CR462 - 20-Jul-2009 - End
					--Prathish@AFS - 29-Nov-2004 - Start
					--IF EachLoad.FromEntityType = 'M' AND EachLoad.ToEntityType = 'A' THEN
					IF (EachLoad.FromEntityType = 'M' OR EachLoad.FromEntityType = 'A') AND EachLoad.ToEntityType = 'A' THEN
						--Prathish@AFS - 29-Nov-2004 - End
						tToAgentComm := tToAgentComm + EachLoad.LoadAmount;
						--tAgentCommPercent := tAgentCommPercent + EachLoad.ReturnValue;
						--Prathish@AFS - 20-Aug-2004 - Start
						--IF NVL(tPriceBasisLoad, '~') = EachLoad.ParentLoadID THEN
						--Prathish@AFS-LIVE5.10/311 - 22-Dec-2005 - Start
						/*
							IF c_DerivedLoad%ISOPEN THEN
								CLOSE c_DerivedLoad;
							END IF;
							OPEN c_DerivedLoad(EachLoad.LoadID, EachLoad.ParentLoadID);
							FETCH c_DerivedLoad INTO tToAgentSharing;
							CLOSE c_DerivedLoad;
						--END IF;
						tToTotalAgentSharing := tToTotalAgentSharing + tToAgentSharing;
						*/
						--Prathish@AFS-LIVE5.10/311 - 22-Dec-2005 - End
						--Jayanti@HSBC FCIS6.5 CR462 - 20-Jul-2009 - Start
						IF tToSharing = 100 AND tLoadBasisPercent = 1 AND EachLoad.LoadAmount != 0 THEN
							tToAgentCommPercent := tToReturnValue;
						ELSE
							--Jayanti@HSBC FCIS6.5 CR462 - 20-Jul-2009 - End
							IF EachLoad.LoadAmount != 0 THEN
								tToAgentCommPercent := tToAgentCommPercent + ROUND((EachLoad.LoadAmount / tSettlementAmt) * 100, 2);
								--Prathish@AFS-LIVE5.10/311 - 22-Dec-2005 - Start
								IF c_DerivedLoad%ISOPEN THEN
									CLOSE c_DerivedLoad;
								END IF;
								OPEN c_DerivedLoad(EachLoad.LoadID, EachLoad.ParentLoadID);
								FETCH c_DerivedLoad
									INTO tToAgentSharing;
								CLOSE c_DerivedLoad;
								tToTotalAgentSharing := tToTotalAgentSharing + tToAgentSharing;
								--Prathish@AFS-LIVE5.10/311 - 22-Dec-2005 - End
							END IF;
							--Jayanti@HSBC FCIS6.5 CR462 - 20-Jul-2009 - Start
						END IF;
						--Jayanti@HSBC FCIS6.5 CR462 - 20-Jul-2009 - End
						--Prathish@AFS - 20-Aug-2004 - End
					ELSIF EachLoad.FromEntityType = 'U' AND EachLoad.ToEntityType = 'A' THEN
						tToAgentDiscount := tToAgentDiscount + EachLoad.LoadAmount;
						--tToAgentDiscountPercent := tAgentDiscountPercent + EachLoad.ReturnValue;
						--Jayanti@HSBC FCIS6.5 CR462 - 20-Jul-2009 - Start
						IF tToSharing = 100 AND tLoadBasisPercent = 1 AND EachLoad.LoadAmount != 0 THEN
							tToAgentDiscountPercent := tToReturnValue;
						ELSE
							--Jayanti@HSBC FCIS6.5 CR462 - 20-Jul-2009 - End
							IF EachLoad.LoadAmount != 0 THEN
								tToAgentDiscountPercent := tToAgentDiscountPercent + ROUND((EachLoad.LoadAmount / tSettlementAmt) * 100, 2); --Prathish@AFS - 20-Aug-2004
								--Jayanti@HSBC FCIS6.5 CR462 - 20-Jul-2009 - Start
							END IF;
							--Jayanti@HSBC FCIS6.5 CR462 - 20-Jul-2009 - End
						END IF;
					END IF;
				END LOOP;
			
				tToAMCComm	  := tToTotalFeeAmount - tToAgentComm;
				tToAMCDiscount  := tToTotalIncentiveAmount - tToAgentDiscount;
				tToNetAMCComm   := tToAMCComm - tToAMCDiscount;
				tToNetAgentComm := tToAgentComm - tToAgentDiscount;
			
				dbg('tToTotalFeeAmount ' || tToTotalFeeAmount);
				dbg('tToAgentComm ' || tToAgentComm);
				dbg('tToAMCDiscount ' || tToAMCDiscount);
				dbg('tToAMCComm ' || tToAMCComm);
				dbg('tToNetAMCComm ' || tToNetAMCComm);
				dbg('tToNetAgentComm ' || tToNetAgentComm);
				dbg('tToFundCapital ' || tToFundCapital);
			
				tPriceRoundingComp := NULL;
			
				tToUnitsRounding := 0;
				tToPriceRounding := 0;
				FOR EachComp IN c_FundComponents(EachRec.ToFundID, EachRec.PriceDate)
				LOOP
				
					tAmountInFBC := EachComp.ComponentValue * EachRec.ConfirmedUnits;
				
					spCmnRound(tAmountInFBC,
							   tRoundingMethodForFBC,
							   tNoOfDecimalsForFBC,
							   NULL,
							   tErrorCode,
							   tErrorDescription,
							   tErrorNumber,
							   tErrorProc,
							   tAmountInFBC);
				
					tPriceRoundingComp := tSubPriceRoundingComp;
				
					IF EachComp.ComponentID = tPriceRoundingComp THEN
						tToPriceRounding := tAmountInFBC;
					ELSIF EachComp.ComponentID = tSwitchInComp THEN
						--Prathish@AFS - 12-Aug-2004 - Changed the Comp ID
						tToOfferPrice := EachComp.ComponentValue;
					END IF;
					--Vasuki@AFS On 16/Nov/2004 Start
					--Even for Switchin Fund the Bid Price to be displayed on Report
					IF EachComp.ComponentID = tSwitchInBidComp THEN
						tSwitchInBidPrice := EachComp.ComponentValue;
					END IF;
					--Vasuki@AFS On 16/Nov/2004 End
				END LOOP;
			
				--Prathish@AFS - 09-Aug-2004 - Start
				IF NOT EachRec.ToFundPriceBasis = tSwitchInComp THEN
					--Prathish@AFS - 12-Aug-2004 - Changed the Comp ID
					tToPriceRounding := 0;
				END IF;
				--Prathish@AFS - 09-Aug-2004 - End
			
				IF tStatus = 'R' THEN
					tToUnitsRounding := tToNetAMCComm - tToNetAgentComm - tToPriceRounding;
				ELSE
					tToUnitsRounding := tToSettlementAmt - tToFundCapital - tToNetAMCComm - tToNetAgentComm - tToPriceRounding;
				END IF;
				dbg('tToSettlementAmt ' || tToSettlementAmt);
				dbg('tToPriceRounding ' || tToPriceRounding);
			
			END IF;
			--Prathish@AFS - 22-Jul-2004 - End
			--Sudhakar@HSBC - FCIS UAT6.2/183 on 04-Aug-2006 Start
			--Deriving all Commission and Discount percentage related components
			IF nvl(tSettlementAmt, 0) <> 0 THEN
				IF tFSISegments = 0 THEN
					--Vazeem@HSBC FCIS6.3 MOCK/443
					--Vazeem@HSBC FCIS6.5 UAT/1129 Start
					--tTotalFeePercent		 := ROUND((tTotalFeeAmount/tSettlementAmt) * 100,2);
					--Jayanti@HSBC FCIS6.5 CR462 - 20-Jul-2009 - Start
					--Vasuki On 18/Sep/2009 For PROD\2133 Start
					--IF (tLoadBasisPercent = 1 AND NVL(tSharing,100) = 100) AND tRetvalEqLoadAmt <> 1 AND NVL(tCDSCSlabCount,1) = 1 THEN
					--Vazeem@HSBC FCIS6.5 UAT/2178 20/10/2009 Start
					--IF (tLoadBasisPercent = 1 AND NVL(tSharing,100) = 100) AND tRetvalEqLoadAmt <> 1 AND (NVL(tCDSCSlabCount,1) = 1 OR tCDSCSlabCount = 0) THEN
					IF (tLoadBasisPercent = 1 AND NOT tBlnSharingExists) AND tRetvalEqLoadAmt <> 1 AND
					   (NVL(tCDSCSlabCount, 1) = 1 OR tCDSCSlabCount = 0) THEN
						--Vazeem@HSBC FCIS6.5 UAT/2178 End
						--Vasuki On 18/Sep/2009 For PROD\2133 End
						dbg('CBV: Case 1');
						--Vazeem@HSBC FCIS6.5 UAT/2278 21/01/2009 (AFS do not want FundComm to be included in Total Fee)
						IF tAFSSpecific = 0 THEN
							tTotalFeePercent := (tTotalFeePercent + tFundCommPercent + tUHAgentLoadPercent);
						ELSE
							tTotalFeePercent := (tTotalFeePercent + tUHAgentLoadPercent);
						END IF;
						tTotalIncentivePercent := (tTotalIncentivePercent);
						tFundCommPercent	   := (tFundCommPercent - tFundAgentCommPercent);
						tFundDiscPercent	   := (tFundDiscPercent);
					ELSE
						--Jayanti@HSBC FCIS6.5 CR462 - 20-Jul-2009 - End
						--Vasuki On 18/Sep/2009 For PROD\2133 Start
						--Binoy UAT/3027 Start
						IF Nvl(EachRec.COEApplied, 0) = 0 THEN
							IF EachRec.TransactionType = '03' THEN
								dbg('CBV: Case 2');
								tTotalFeePercent	   := ROUND((tTotalTransactionCharges / tGrossAmt) * 100, 2);
								tTotalIncentivePercent := ROUND((tTotalIncentiveAmount / tGrossAmt) * 100, 2);
								tFundCommPercent	   := ROUND((tFundComm / tGrossAmt) * 100, 2);
								tFundDiscPercent	   := ROUND((tFundDiscount / tGrossAmt) * 100, 2);
							ELSE
								--Vasuki On 18/Sep/2009 For PROD\2133 End
								dbg('CBV: Case 3');
								tTotalFeePercent := ROUND((tTotalTransactionCharges / tSettlementAmt) * 100, 2);
								--Vazeem@HSBC FCIS6.5 UAT/1129 End
								tTotalIncentivePercent := ROUND((tTotalIncentiveAmount / tSettlementAmt) * 100, 2);
								tFundCommPercent	   := ROUND((tFundComm / tSettlementAmt) * 100, 2);
								tFundDiscPercent	   := ROUND((tFundDiscount / tSettlementAmt) * 100, 2);
							END IF; --Vasuki On 18/Sep/2009 For PROD\2133
						END IF;
						--Binoy UAT/3027 End
						--Jayanti@HSBC FCIS6.5 CR462 - 20-Jul-2009 - Start
					END IF;
					--Jayanti@HSBC FCIS6.5 CR462 - 20-Jul-2009 - End
				END IF; --Vazeem@HSBC FCIS6.3 MOCK/443
				--Jayanti@HSBC FCIS6.5 CR462 - 20-Jul-2009 - Start
				--Vasuki On 18/Sep/2009 For PROD\2133 Start
				--IF (tLoadBasisPercent = 1 AND NVL(tSharing,100) = 100) AND tRetvalEqLoadAmt <> 1 AND  NVL(tCDSCSlabCount,1) = 1 THEN
				--Vazeem@HSBC FCIS6.5 UAT/2178 20/10/2009 Start
				--IF (tLoadBasisPercent = 1 AND NVL(tSharing,100) = 100) AND tRetvalEqLoadAmt <> 1 AND  (NVL(tCDSCSlabCount,1) = 1 OR tCDSCSlabCount = 0) THEN
				IF (tLoadBasisPercent = 1 AND NOT tBlnSharingExists) AND tRetvalEqLoadAmt <> 1 AND (NVL(tCDSCSlabCount, 1) = 1 OR tCDSCSlabCount = 0) THEN
					--Vazeem@HSBC FCIS6.5 UAT/2178 End
					--Vasuki On 18/Sep/2009 For PROD\2133 End
					dbg('CBV: Case 4');
					tAgentCommPercent	 := (tTotalAgentCommPercent);
					tAgentDiscountPercent := (tAgentDiscountPercent);
				ELSE
					--Jayanti@HSBC FCIS6.5 CR462 - 20-Jul-2009 - End
					--Vasuki On 18/Sep/2009 For PROD\2133 Start
					--Binoy UAT/3027
					IF Nvl(EachRec.COEApplied, 0) = 0 THEN
						IF EachRec.TransactionType = '03' THEN
							dbg('CBV: Case 5');
							tAMCCommPercent	   := ROUND((tAMCComm / tGrossAmt) * 100, 2);
							tAMCDiscountPercent   := ROUND((tAMCDiscount / tGrossAmt) * 100, 2);
							tAgentCommPercent	 := ROUND((tTotalAgentComm / tGrossAmt) * 100, 2);
							tAgentDiscountPercent := ROUND((tAgentDiscount / tGrossAmt) * 100, 2);
						ELSE
							--Vasuki On 18/Sep/2009 For PROD\2133 End
							dbg('CBV: Case 6');
							tAMCCommPercent	   := ROUND((tAMCComm / tSettlementAmt) * 100, 2);
							tAMCDiscountPercent   := ROUND((tAMCDiscount / tSettlementAmt) * 100, 2);
							tAgentCommPercent	 := ROUND((tTotalAgentComm / tSettlementAmt) * 100, 2);
							tAgentDiscountPercent := ROUND((tAgentDiscount / tSettlementAmt) * 100, 2);
						END IF; --Vasuki On 18/Sep/2009 For PROD\2133
					END IF;
					--Binoy UAT/3027
					--Jayanti@HSBC FCIS6.5 CR462 - 20-Jul-2009 - Start
				END IF;
				--Binoy UAT/3027 Start
				IF EachRec.COEApplied <> 0 THEN
					tAgentCommPercent	 := tTotalAgentCommPercent;
					tAgentDiscountPercent := tAgentDiscountPercent;
					--tFundCommPercent		 := (tFundCommPercent-tFundAgentCommPercent);
					--dummy assignment
					tFundDiscPercent := (tFundDiscPercent);
					IF Nvl(tAMCComm, 0) > 0 THEN
						tAMCCommPercent := (tTotalFeePercent - tAgentCommPercent - tAMCAgentLoadPercent);
					ELSE
						tAMCCommPercent := 0;
					END IF;
					tAMCDiscountPercent := (tTotalIncentivePercent - tAgentDiscountPercent);
				END IF;
				--Binoy UAT/3027 Start
				--Jayanti@HSBC FCIS6.5 CR462 - 20-Jul-2009 - End
			END IF;
			--Sudhakar@HSBC - FCIS UAT6.2/183 on 04-Aug-2006 End
		
			--Anil@HSBC-SGP Migraton on 24-Nov-2008  Start >>
			--Narmada @AFS-LIVE5.10/380 on 19-JUN-2006 Start   <<
			tNetAmount		:= 0;
			tNetAmountWithBEL := 0;
		
			IF EachRec.TransactionType = '02' THEN
				tNetAmount := (tSettlementAmt - tNetAMCComm - tNetAgentComm);
			ELSIF EachRec.TransactionType = '03' AND EachRec.RefType = 'CL' THEN
				--If Settlement basis is gross then net amount = Cx settlement amt-Netamccomm-Netagentcomm
				--else net amount = Cx settlement amt-Netamccomm
				IF tSettlementBasedOn = 'G' THEN
					tNetAmount := (tCancellationTxnSettlementAmt - tNetAMCComm - tNetAgentComm);
				ELSE
					tNetAmount := (tCancellationTxnSettlementAmt - tNetAMCComm);
				END IF;
				--Vijay@HSBC FCIS6.5 UAT/2704 Start- For 'CL' type the TotalFeeAmount is going as "0"
				IF tAFSSpecific <> 0 THEN
					tTotalTransactionCharges := tTotalFeeAmount;
				END IF;
				--Vijay@HSBC FCIS6.5 UAT/2704 End
			ELSIF EachRec.TransactionType = '03' AND EachRec.RefType IN ('03', 'PS') THEN
				tNetAmountWithBEL := (tSettlementAmt + tNetAMCComm + tNetAgentComm);
			END IF;
			--Narmada @AFS-LIVE5.10/380 on 19-JUN-2006 End   >>
			--Anil@HSBC-SGP Migraton on 24-Nov-2008  End	 <<
		
			--Thulasiram / Vasuki on 06/Feb/2009 for Prod/1818  Start
			--For one of the Redemption transaction Sharecapital, Sharepremium and Income populated as null
			--Because of this EOD was aborted in GL Extraction.We couldn't replicate the same again as
			-- on the same day almost same time one more transaction for the same combination of Fund,UH,Txn date and Price date
			--exctracted successfully. We have put a preventive fix to skip those transactions when any of the component becomes null.
			IF tFundCapital IS NULL OR tShareCapital IS NULL OR tSharePremium IS NULL OR tIncome IS NULL OR tOfferPrice IS NULL OR tBidPrice IS NULL THEN
				RAISE TxnCompNullError;
			END IF;
			--Thulasiram / Vasuki on 06/Feb/2009 for Prod/1818  End
		
			BEGIN
				INSERT INTO TxnComponentsTbl_Custom
					(TransactionNumber,
					 TransactionDate,
					 PriceDate,
					 FundID,
					 TxnCcy,
					 TxnStatus,
					 OldTransactionNumber,
					 Units,
					 SettlementAmount,
					 FundCapital,
					 ShareCapital,
					 SharePremium,
					 TotalFeeAmount,
					 TotalFeePercent,
					 AMCComm,
					 AMCCommPercent,
					 AgentComm,
					 AgentCommPercent,
					 TotalIncentiveAmount,
					 TotalIncentivePercent,
					 AMCDiscount,
					 AMCDiscountPercent,
					 AgentDiscount,
					 AgentDiscountPercent,
					 NetAMCComm,
					 NetAgentComm,
					 PriceRounding,
					 UnitRounding,
					 Penalty,
					 AgentPenalty,
					 AMCPenalty,
					 BackEndLoad,
					 AgentBackEndLoad,
					 AMCBackEndLoad,
					 FundBackEndLoad,
					 ToFundCapital,
					 ToAMCComm,
					 ToAMCCommPercent,
					 ToAgentComm,
					 ToAgentCommPercent,
					 ToAMCDiscount,
					 ToAMCDiscountPercent,
					 ToAgentDiscount,
					 ToAgentDiscountPercent,
					 ToNetAMCComm,
					 ToNetAgentComm,
					 ActualSettlementAmount,
					 SwitchInFeeAmount,
					 SwitchIncentiveAmount,
					 SwitchInFeePercent,
					 SwitchInIncentivePercent,
					 ToUnitsRounding,
					 SwitchInPriceRounding,
					 OfferPrice,
					 BidPrice,
					 SwitchInOfferPrice
					 --Prathish@AFS - 09-Aug-2004 - Start
					,
					 FrontEndLoad,
					 TotalDiscount,
					 CancellationSettlementAmt,
					 MarketAdjustment,
					 CancellationTxnAMCComm,
					 CancellationTxnAgentComm,
					 SettlementAmountInTxnCcy,
					 AgentCommInTxnCcy,
					 TransactionFee
					 --Prathish@AFS - 09-Aug-2004 - End
					 --Prathish@AFS - 20-Aug-2004 - Start
					,
					 AgentSharing,
					 SwitchInAgentSharing,
					 SwitchInTransactionFee,
					 SwitchInUnits,
					 SwitchInFundID
					 --Prathish@AFS - 20-Aug-2004 - End
					 --Vasuki@AFS On 04/Oct/2004 Start
					,
					 SettleAmtinUHCcy,
					 SettleAmtinToUHCcy
					 --Vasuki@AFS On 04/Oct/2004 End
					 --Vasuki@AFS On 16/Nov/2004 Start
					,
					 DeclaredNAV,
					 SwitchInDeclaredNAV,
					 SwitchInBidPrice
					 --Vasuki@AFS On 16/Nov/2004 End
					,
					 SettlementBasis --Prathish@AFS - 23-Dec-2004
					,
					 FMProfitOrLoss,
					 TransactionCharges --Prathish@AFS - 30-Mar-2005
					,
					 CancellationPrice --Prathish@AFS - BO#212 - 20-Apr-2005
					,
					 CancellationTxnGain --Sudhakar@AFS-UAT5.10/59 on 03-May-2005
					 --Ashok@AFS-LIVE5.10/344 on 15-Feb -2006 Start <<
					,
					 Income
					 --Ashok@AFS-LIVE5.10/344 on 15-Feb -2006 End <<
					 --Vazeem@HSBC FCIS6.2 UAT/100 On 12-May-2006 Start
					,
					 FundComm,
					 FundCommPercent,
					 FundDiscount,
					 FundDiscPercent,
					 NetFundComm
					 --Vazeem@HSBC FCIS6.2 UAT/100 On 12-May-2006 End
					 --Prathish@HSBC - Universe Upgrade FCIS 6.3 - 15-Sep-2006 - Start
					,
					 EUSDPerUnit,
					 EUSDRate,
					 EUSDAmount
					 --Prathish@HSBC - Universe Upgrade FCIS 6.3 - 15-Sep-2006 - End
					 --Anil@HSBC-SGP Migraton on 24-Nov-2008 Start   >>
					 --Narmada @AFS-LIVE5.10/380 on 19-JUN-2006 Start   <<
					,
					 NetAmount,
					 NetAmountWithBEL
					 --Narmada @AFS-LIVE5.10/380 on 28-JUL-2006 End	  >>
					 --Anil@HSBC-SGP Migraton on 24-Nov-2008	End	 <<
					 )
				VALUES
					(tTransactionNumber,
					 tTransactionDate,
					 tPriceDate,
					 tFundID,
					 tTransactionCurrency,
					 tStatus,
					 tOldTransactionNumber,
					 EachRec.UnitsConfirmed,
					 tSettlementAmt,
					 tFundCapital,
					 tShareCapital,
					 tSharePremium
					 --Vazeem@HSBC FCIS6.5 UAT/1129 Start
					 --, tTotalFeeAmount
					,
					 tTotalTransactionCharges
					 --Vazeem@HSBC FCIS6.5 UAT/1129 End
					,
					 tTotalFeePercent,
					 tAMCComm,
					 tAMCCommPercent,
					 tTotalAgentComm,
					 tAgentCommPercent,
					 tTotalIncentiveAmount,
					 tTotalIncentivePercent,
					 tAMCDiscount,
					 tAMCDiscountPercent,
					 tAgentDiscount,
					 tAgentDiscountPercent,
					 tNetAMCComm,
					 tNetAgentComm,
					 tPriceRounding,
					 tUnitsRounding
					 --Prathish@AFS-LIVE5.10/106 - 24-Jun-2005 - Start
					 --, 0
					,
					 tPenalty
					 --Prathish@AFS-LIVE5.10/106 - 24-Jun-2005 - End
					,
					 0,
					 0,
					 0,
					 0,
					 0,
					 0,
					 tToFundCapital,
					 tToAMCComm,
					 tToAMCCommPercent,
					 tToAgentComm,
					 tToAgentCommPercent,
					 tToAMCDiscount,
					 tToAMCDiscountPercent,
					 tToAgentDiscount,
					 tToAgentDiscountPercent,
					 tToNetAMCComm,
					 tToNetAgentComm,
					 tPaidOrReceived,
					 tToTotalFeeAmount,
					 tToTotalIncentiveAmount,
					 tToTotalFeePercent,
					 tToTotalIncentivePercent,
					 tToUnitsRounding,
					 tToPriceRounding,
					 tOfferPrice,
					 tBidPrice,
					 tToOfferPrice
					 --Prathish@AFS - 09-Aug-2004 - Start
					,
					 tFEL,
					 tTotalDiscount,
					 tCancellationTxnSettlementAmt,
					 tMarketAdjustment,
					 tCancellationTxnAMCComm,
					 tCancellationTxnAgentComm,
					 tSettlementAmountInTxnCcy,
					 tAgentCommInTxnCcy,
					 tTransactionFee
					 --Prathish@AFS - 09-Aug-2004 - End
					 --Prathish@AFS - 20-Aug-2004 - Start
					,
					 tTotalAgentSharing,
					 tToTotalAgentSharing,
					 tToTransactionFee,
					 EachRec.ConfirmedUnits,
					 EachRec.ToFundID
					 --Prathish@AFS - 20-Aug-2004 - End
					,
					 tUHSettlementAmt,
					 tToUHSettlementAmt
					 --Vasuki@AFS On 16/Nov/2004 Start
					,
					 tFromDeclaredNAV,
					 tToDeclaredNAV,
					 tSwitchInBidPrice
					 --Vasuki@AFS On 16/Nov/2004 End
					,
					 tSettlementBasedOn --Prathish@AFS - 23-Dec-2004
					,
					 tFMProfitOrLoss,
					 tTransactionCharges --Prathish@AFS - 30-Mar-2005
					,
					 tCanxPrice --Prathish@AFS - BO#212 - 20-Apr-2005
					,
					 tCancellationTxnGain --Sudhakar@AFS-UAT5.10/59 on 03-May-2005
					 --Ashok@AFS-LIVE5.10/344 on 15-Feb -2006 Start <<
					,
					 tIncome
					 --Ashok@AFS-LIVE5.10/344 on 15-Feb -2006 End <<
					 --Vazeem@HSBC FCIS6.2 UAT/100 On 12-May-2006 Start
					,
					 tFundComm,
					 tFundCommPercent,
					 tFundDiscount,
					 tFundDiscPercent,
					 tNetFundComm
					 --Vazeem@HSBC FCIS6.2 UAT/100 On 12-May-2006 End
					 --Prathish@HSBC - Universe Upgrade FCIS 6.3 - 15-Sep-2006 - Start
					,
					 tEUSDPerUnit,
					 tEUSDRate,
					 tEUSDAmount
					 --Prathish@HSBC - Universe Upgrade FCIS 6.3 - 15-Sep-2006 - End
					 --Anil@HSBC-SGP Migraton on 24-Nov-2008	Start >>
					 --Narmada @AFS-LIVE5.10/380 on 19-JUN-2006 Start   <<
					,
					 tNetAmount,
					 tNetAmountWithBEL
					 --Narmada @AFS-LIVE5.10/380 on 28-JUL-2006 End	  >>
					 --Anil@HSBC-SGP Migraton on 24-Nov-2008	End	 <<
					 );
				dbg('Row Count' || SQL%ROWCOUNT);
			
				--Raman Starts Changes on 20-09-2006 For FCIS6.4-HSBC-FS#7.Override Transaction Components
				--Vazeem@HSBC FCIS6.5 UAT/2200 11/11/2009 Uncommented the below code to insert into txnintrem....
				--Prathish@AFS - BO#201 - 22-Apr-2005 - Start
				IF tAFSSpecific <> 0 AND EachRec.TransactionType = '03' AND EachRec.PaymentMode = 'T' THEN
				
					tBankCode := NULL;
				
					IF c_EntityDetails%ISOPEN THEN
						CLOSE c_EntityDetails;
					END IF;
				
					--Vazeem@HSBC FCIS6.5 UAT/2200 Start
					--tBankCode := EachRec.DraweeBankCode;
					FOR cc IN cur_TxnSettlementTbl(EachRec.TransactionNumber)
					LOOP
						IF NVL(cc.SETTLEMENTSTATUS, 'N') <> 'R' THEN
							tBankCode := cc.DraweeBankCode;
							EXIT;
						END IF;
					END LOOP;
					--Vazeem@HSBC FCIS6.5 UAT/2200 End
				
					--Anil@AFS-UAT5.10/66 on 10-May-2005 Start >>
					--Should not populate for BKSGNABANK as this dummy bank created in AFS.
					IF tBankCode != 'BKSGNABANK' THEN
						--Anil@AFS-UAT5.10/66 on 10-May-2005 End <<
						tLevelNumber := 1;
						OPEN c_EntityDetails(tBankCode, 'K', EachRec.TransactionCurrency);
						LOOP
							FETCH c_EntityDetails
								INTO tBankName, tAddressLine1, tAddressLine2, tAddressLine3, tAddressLine4, tZipCode, tCountry, tBICCode, tBankCode, tAccountNumber, tAccountName;
						
							EXIT WHEN c_EntityDetails%NOTFOUND OR tLevelNumber > 4;
						
							INSERT INTO TxnIntermediaryBankDetailsTbl
								(TransactionNumber,
								 LevelNumber,
								 BankCode,
								 BankName,
								 AddressLine1,
								 AddressLine2,
								 AddressLine3,
								 AddressLine4,
								 ZipCode,
								 Country,
								 BICCode,
								 AccountNumber,
								 AccountName)
							VALUES
								(EachRec.TransactionNumber,
								 tLevelNumber,
								 tBankCode,
								 tBankName,
								 tAddressLine1,
								 tAddressLine2,
								 tAddressLine3,
								 tAddressLine4,
								 tZipCode,
								 tCountry,
								 tBICCode,
								 tAccountNumber,
								 tAccountName);
							tLevelNumber := tLevelNumber + 1;
							CLOSE c_EntityDetails;
							OPEN c_EntityDetails(tBankCode, 'K', EachRec.TransactionCurrency);
						END LOOP;
					END IF; --Anil@AFS-UAT5.10/66 on 10-May-2005
				END IF;
				--Prathish@AFS - BO#201 - 22-Apr-2005 - End
				--Raman Ends Changes on 20-09-2006 For FCIS6.4-HSBC-FS#7.Override Transaction Components
			
			EXCEPTION
				WHEN OTHERS THEN
					ROLLBACK;
					--Prathish@AFS-LIVE5.10/311 - 22-Dec-2005 - Start
					tErrorCode		:= 'I-FAIL';
					tErrorDescription := SUBSTR(SQLERRM, 1, 200);
					--Prathish@AFS-LIVE5.10/311 - 22-Dec-2005 - End
					dbg('Error Code ' || SQLERRM);
					Dbg(DBMS_UTILITY.FORMAT_ERROR_BACKTRACE);
					--Prathish@AFS-LIVE5.10/199 - 10-Aug-2005 - Start
					spInsertEodErrorLogTbl(EachRec.TransactionNumber,
										   'TransactionNumber',
										   'E-SQLERR',
										   20058,
										   tErrorDescription,
										   ipDate,
										   SYSDATE,
										   'spPopulateTxnComponents');
					--Prathish@AFS-LIVE5.10/199 - 10-Aug-2005 - End
					spInsertResultTbl(tErrorCode, 'spPopulateTxnComponents', tErrorDescription, 'spPopulateTxnComponents', ipKeyString, '20054');
					--dbg('Error Code ' || tErrorCode);
					--Maruthi@HSBC FCIS 6.5 /UT1023 Starts 15-Apr0-07
					-- COMMIT;
					IF NVL(ipCommitFlag, 'Y') = 'Y' THEN
						COMMIT;
					END IF;
					--Maruthi@HSBC FCIS 6.5 /UT1023 Starts 15-Apr0-07
					--Prathish@AFS-LIVE5.10/311 - 22-Dec-2005 - Start
					RAISE tUserException;
					--Prathish@AFS-LIVE5.10/311 - 22-Dec-2005 - End
			END;
		EXCEPTION
			WHEN tFetchNext THEN
				     --FCIS_12.4.0.0.0$HSBCHK_R17 - Malar :: Sonar fix:: 4-Aug-2020 :: Start
				--NULL;
				dbg('Going to tFetchNext exception');
				     --FCIS_12.4.0.0.0$HSBCHK_R17 - Malar :: Sonar fix :: 4-Aug-2020 :: Start
				--Thulasiram / Vasuki on 06/Feb/2009 for Prod/1818 Start
			WHEN TxnCompNullError THEN
				spInsertEodErrorLogTbl(EachRec.TransactionNumber,
									   'TransactionNumber',
									   'E-NULERR',
									   20058,
									   'One of GL compnent is Null' || tFundCapital || ',' || tShareCapital || ',' || tSharePremium || ',' || tIncome || ',' ||
									   tOfferPrice || tBidPrice,
									   ipDate,
									   SYSDATE,
									   'spPopulateTxnComponents');
				IF NVL(ipCommitFlag, 'Y') = 'Y' THEN
					COMMIT;
				END IF;
				--Thulasiram / Vasuki on 06/Feb/2009 for Prod/1818 End
			WHEN OTHERS THEN
				ROLLBACK;
				--Prathish@AFS-LIVE5.10/311 - 22-Dec-2005 - Start
				tErrorCode		:= 'I-FAIL';
				tErrorDescription := SUBSTR(SQLERRM, 1, 200);
				--Prathish@AFS-LIVE5.10/311 - 22-Dec-2005 - End
				dbg('Error Code ' || SQLERRM);
				Dbg(DBMS_UTILITY.FORMAT_ERROR_BACKTRACE);
				--Prathish@AFS-LIVE5.10/199 - 10-Aug-2005 - Start
				spInsertEodErrorLogTbl(EachRec.TransactionNumber,
									   'TransactionNumber',
									   'E-SQLERR',
									   20058,
									   tErrorDescription,
									   ipDate,
									   SYSDATE,
									   'spPopulateTxnComponents');
				--Prathish@AFS-LIVE5.10/199 - 10-Aug-2005 - End
				spInsertResultTbl(tErrorCode, 'spPopulateTxnComponents', tErrorDescription, 'spPopulateTxnComponents', ipKeyString, '20054');
				--dbg('Error Code ' || tErrorCode);
				--Maruthi@HSBC FCIS 6.5 /UT1023 Starts 15-Apr0-07
				-- COMMIT;
				IF NVL(ipCommitFlag, 'Y') = 'Y' THEN
					COMMIT;
				END IF;
				--Maruthi@HSBC FCIS 6.5 /UT1023 Starts 15-Apr0-07
				--Prathish@AFS-LIVE5.10/311 - 22-Dec-2005 - Start
				RAISE tUserException;
				--Prathish@AFS-LIVE5.10/311 - 22-Dec-2005 - End
		END;
	END LOOP;
	IF tErrorCode != 'I-SUCCESS' THEN
		tErrorCode		:= 'I-FAIL';
		tErrorDescription := 'Activity not completed';
		tErrorNumber	  := 20054;
		spInsertResultTbl(tErrorCode, '', tErrorDescription, '', ipKeyString, tErrorNumber);
		RAISE tUserException;
	ELSE
		tErrorCode		:= 'I-SUCCESS';
		tErrorDescription := 'Activity completed';
		tErrorNumber	  := 20056;
		spInsertResultTbl(tErrorCode, '', tErrorDescription, '', ipKeyString, tErrorNumber);
	END IF;
	dbg('Error Code ' || tErrorCode);
	--Maruthi@HSBC FCIS 6.5 /UT1023 Starts 15-Apr0-07
	-- COMMIT;
	IF NVL(ipCommitFlag, 'Y') = 'Y' THEN
		COMMIT;
	END IF;
	--Maruthi@HSBC FCIS 6.5 /UT1023 Starts 15-Apr0-07
EXCEPTION
	WHEN tUserException THEN
		ROLLBACK;
		tErrorNumber := 20054;
		spInsertResultTbl(tErrorCode, '', tErrorDescription, '', ipKeyString, tErrorNumber);
		--Maruthi@HSBC FCIS 6.5 /UT1023 Starts 15-Apr0-07
		-- COMMIT;
		IF NVL(ipCommitFlag, 'Y') = 'Y' THEN
			COMMIT;
		END IF;
		--Maruthi@HSBC FCIS 6.5 /UT1023 Starts 15-Apr0-07
	WHEN OTHERS THEN
		ROLLBACK;
		spInsertResultTbl(tErrorCode, 'spPopulateTxnComponents', tErrorDescription, 'spPopulateTxnComponents', ipKeyString, '20054');
		dbg('Error Code ' || tErrorCode);
		Dbg(DBMS_UTILITY.FORMAT_ERROR_BACKTRACE);
		COMMIT;
		RAISE tUserException;
END;
/