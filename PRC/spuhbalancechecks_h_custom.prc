create or replace procedure spuhbalancechecks_h_custom(ipunitholderid           consolidatedtxntbl.unitholderid%type DEFAULT Null,
                                              ipfundid                 consolidatedtxntbl.fundid%type,
                                              iptofundid               consolidatedtxntbl.tofundid%type,
                                              iptransactiontype        consolidatedtxntbl.transactiontype%type,
                                              iptransactionmode        consolidatedtxntbl.transactionmode%type,
                                              ipunitsapplied           consolidatedtxntbl.unitsapplied%type,
                                              ipamountapplied          consolidatedtxntbl.amountapplied%type,
                                              ippolicynumber           consolidatedtxntbl.policynumber%type,
                                              ipproductid              consolidatedtxntbl.productid%type,
                                              ipdate                   consolidatedtxntbl.MAKER_DT_STAMP%type,
                                              iptransactionnumber      consolidatedtxntbl.transactionnumber%type,
                                              ipsourceid               consolidatedtxntbl.sourceid%type,
                                              ipmoduleid               consolidatedtxntbl.moduleid%type,
                                              ipfbccy                  funddemographicstbl.fundbasecurrency%type,
                                              iptofbccy                funddemographicstbl.fundbasecurrency%type,
                                              ipautoredemptionallowed  generaloperatingrulestbl.autoredemptionallowed%type,
                                              ipminimumbalancetype     generaloperatingrulestbl.minimumbalancetype%type,
                                              ipminimumbalance         generaloperatingrulestbl.minimumbalance%type,
                                              ipdecimalsforunits       sharescharacteristicstbl.noofdecimalsforunits%type,
                                              iproundruleunits         txnprocessingrulestbl.roundofftruncateunits%type,
                                              iptodecimalsforunits     sharescharacteristicstbl.noofdecimalsforunits%type,
                                              iptoroundruleunits       txnprocessingrulestbl.roundofftruncateunits%type,
                                              operror                  out spresulttbl%rowtype,
                                              ipLinktoUnSettledInflows Boolean := FALSE,
                                              ipCheckAmtUnits In Boolean,
                                              opNetUnits      Out Consolidatedtxntbl.UnitsApplied%type,
                                              opNetBal        Out Consolidatedtxntbl.AmountApplied%type,
                                              ipCif                IN UnitholderTbl.CifNumber%Type DEFAULT NULL,
                                              ipCifUhFlag          IN Varchar2 := 'U',
                                              ipIncCurrTxn         in boolean := false,
                                              ipAppDate            IN Date := Null,
                                              ipUserID             IN UserProfileTbl.UserID%TYPE := NULL,
                                              ipKeyString          IN SpResultTbl.KeyString%TYPE := NULL,
                                              ipAmountBlockAllowed IN generaloperatingrulestbl.AmountBlockAllowed%Type := 0,
                                              ipBlockTxnNumber     In TxnDetailsTbl.BlockTxnNumber%Type := Null,
                                              ipAgeOutPreference	IN 		TxnDetailsTbl.UnitsClassification%TYPE := NULL
                                              ) as
/*------------------------------------------------------------------------------------------
** This source is part of the Oracle FLEXCUBE Investor Servicing Software Product.
** Copyright © 1995 - 2017 Oracle and/or its affiliates.  All rights reserved.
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
*/
/*
  
  Package Name        :   pkgTransactionBll
  Written by          :   Prasanna
  Written Date        :   17th July 2004.
  **  Last Modified By        : Soumyaknata Pattanaik
  **  Last Modified On        : 24/08/2005
  **  Last Modified Reason    : FCIS6.1 - 9NT331 - HDFC/PWT/V 22 - Changes made for HDFC
  **  Last Modified By        : Jayita Mazumdar
  **  Last Modified On        : 04/04/2006
  **  Last Modified Reason    : FCIS6.3 - 9NT418 - Changes made for HDFC Requirement 3.3
  **  Last Modified By        : S.Jegadeesh Pandian
  **  Last Modified On        : 20/09/2006
  **  Last Modified Reason    : K-Asset Retro - Internal fix
  **  Last Modified By        : Pavan Vaidyula
  **  Last Modified On        : 08-JAN-2007
  **  Last Modified Reason    : FCIS6.5 HSBC FS#3.25, Minimum Holding Check Requirement
  **  Last Modified By        : S.Vasundra Devi
  **  Last Modified On        : 07/02/2007
  **  Last Modified Reason    : FCIS6.5 ITR1 SCF #146
  **  Last Modified By        : T Prakash Kumar
  **  Last Modified On        : 17/02/2007
  **  Last Modified Reason    : FCIS6.5 - ITR2 - SCF#1
  **  Last Modified By        : Binoy
  **  Last Modified On        : 20/02/2007
  **  Last Modified Reason    : FCIS6.5 - ITR2 - SCF#10
  **  Last Modified By        : Rakhi
  **  Last Modified On        : 09-09-2009
  **  Last Modified Reason    : FCIS v9.0 Mashreq Retro
  
  **  Last Modified By        : Sajosh/ShankarV
  **  Last Modified On        : 19-Dec-2013
  **  Modified Reason         : Including the current transaction units twice,for validationg the netunit balance when the clientcntry NETUNALLOTEDAMT is on.
  **  Search string	          : 9NT1588_FCIS_12.0.1.0.0_SUPPORT_SFR1#17972635
 
 ** Last Modified By             :  Sandhya Kalaivanan
 ** Last Modified On    	 :  09-Oct-2014
 ** Modified reason              :  FCIS_12.0.3.0.0_SUPPORT_SFR#19504257
 ** Search String      		 : FCIS_12.0.4_Forward_Porting_SFR#19784713
 
** Last Modified By         	: Joseph Raju Kurien
** Last Modified On       	 	: 04-May-2016
** Modified reason 				: For HSBC upgrade

** Last Modified By         	: Bikrant Amrit
** Last Modified On       	 	: 22-May-2019
** Modified reason 				: for HSBCUKTA

/************************************************************************/
  pkdeclarednav          fundpricehdrtbl.declarednav%type;
  pkinflowunits          fundpricehdrtbl.outstandingunits%type := 0;
  pkinflowvalue          fundpricehdrtbl.totalnetasset%type := 0;
  pkoutflowunits         fundpricehdrtbl.outstandingunits%type := 0;
  pkoutflowvalue         fundpricehdrtbl.totalnetasset%type := 0;
  pkoutbaseprice         fundpricedetailtbl.transactionbaseprice%type;
  --Keerthi :: R13 SONAR Changes
  --commenting unused variable
  --pkinbaseprice          fundpricedetailtbl.transactionbaseprice%type;
  ttemptxntype           consolidatedtxntbl.transactiontype%type;
  --Keerthi :: R13 SONAR Changes
  --commenting unused variables
  --ttempfundid            consolidatedtxntbl.fundid%type;
  --ttempfundccy           funddemographicstbl.fundbasecurrency%type;
  ttempamount            fundpricehdrtbl.totalnetasset%type;
  ttempunits             fundpricehdrtbl.outstandingunits%type;
  tsourceid              consolidatedtxntbl.sourceid%type := ipsourceid;
  tnumexchangerate       exchangeratetbl.buyrate%type;
  tnumeuroequivalent     number;
  tstrratetype           varchar2(1);
  tstrbuysrcserialno     exchangeratetbl.serialnumber%type;
  tstrsellsrcserialno    exchangeratetbl.serialnumber%type;
  tstrderivedsrcserialno exchangeratetbl.serialnumber%type;
  --CURRENCY DETAILS
  tfundbaseccy   currencytbl%rowtype;
  --Keerthi :: R13 SONAR Changes
  --commenting unused variables
  --ttofundbaseccy currencytbl%rowtype;
  --tdonotcontinue boolean;
  --Soumyakant Starts change on 23-08-2005 for FCIS6.1- 9NT331 - HDFC/PWT/V 22, For validation of fundbalance in final Check
  tnetunallotedamt NUMBER(1) := 0;
  --Soumyakant Ends change on 23-08-2005 for FCIS6.1 - 9NT331 - HDFC/PWT/V 22
  -- Amrit Ranjan Start SICREDI/PWT-UT/018 on Date 13/09/2006
  tBlockedAmount AmountBlockLedgerTbl.BlockedAmount%type;
  -- Amrit Ranjan End SICREDI/PWT-UT/018 on Date 13/09/2006
  --Prakash@FCIS6.5 - HSBC/6.5/ITR2/SCF#1 - 17/02/2007 - Start
  pkAppDate SysParamTbl.DateToday%Type := ipAppDate;
  --Prakash@FCIS6.5 - HSBC/6.5/ITR2/SCF#1 - 17/02/2007 - End
  
  --Joseph for HSBC upgrade start
  tIncCurrTxn                Varchar2(1):=0; --Vazeem@HSBC FCIS6.3 UAT/346 On 27-Nov-2006
  --javeed on 30-Dec-2009 For Bermuda Phase1 FCIS6.5.HSBCK3.0 - Minimum Holdings Check validation at transaction level Start
  tBERMUDASPECIFIC        Clientctrytbl.Functionapplicable%TYPE;
  tuhbal                  UnitHolderFundTbl.UnitBalance%TYPE;
  --javeed on 30-Dec-2009 For Bermuda Phase1 FCIS6.5.HSBCK3.0 - Minimum Holdings Check validation at transaction level END
  ipValidationCCY           FUNDCUSTOMINFOTBL_CUSTOM.Minmaxcurrency%TYPE;
  ipValidationExchgRtSrc    FUNDCUSTOMINFOTBL_CUSTOM.Minmaxexchangeratesource%TYPE;
  --Joseph for HSBC upgrade end  
  tAgeingBasedOn        	GeneralOperatingRulesTbl.AgeingBasedOn%TYPE;
  tFluctuationPercent   	NUMBER (6,2);
  --FCIS_12.4.0.0.0$HSBCUKTA_R6-Sprint12:: UKTA-6995 :: Bikrant Amrit :: 09-Apr-2019 ::Starts
  tOutflowbuffer			ENTITYBASETBL_CUSTOM.OUTFLOWBUFFER%TYPE;
  --Keerthi :: R13 SONAR Changes
  --commenting unused variable
  --tTempCheck				PLS_INTEGER :=0;
  --FCIS_12.4.0.0.0$HSBCUKTA_R6-Sprint12:: UKTA-6995 :: Bikrant Amrit :: 09-Apr-2019 ::Ends
  --FCIS_12.4.0.0.0$HSBCUKTA_R6-Sprint13:: UKTA-7594 :: Bikrant Amrit :: 22-Apr-2019 ::Starts
  tUkspecific		CLIENTCTRYAMCTBL_CUSTOM.FUNCTIONAPPLICABLE%TYPE;
  tAmcid			FUNDDEMOGRAPHICSTBL.AMCID%TYPE;
  --FCIS_12.4.0.0.0$HSBCUKTA_R6-Sprint13:: UKTA-7594 :: Bikrant Amrit :: 22-Apr-2019 ::Ends
  tcdscconvoption	FUNDCUSTOMINFOTBL_CUSTOM.cdscconvoption%TYPE;
  tPcount			PLS_INTEGER;
  --FCIS_12.4.0.0.0$HSBCHK_R15 :: Avg Cost  :: 24APR2020  :: POOJA YADAV :: STARTS
  tHOLDINGUNITSINTBC		FUNDPREFERENCEHDRTBL_CUSTOM.HOLDINGUNITSINTBC%TYPE;
  --FCIS_12.4.0.0.0$HSBCHK_R15 :: Avg Cost  :: 24APR2020  :: POOJA YADAV :: ENDS
  --Chandrakanth@UAT/1025 Changes 03-JUN-20 Starts
  tMMFFund          	NUMBER :=0;
  tSwitchPref       	VARCHAR2(1);
  tNewMoney         	unitholderfundtbl_custom.newmoney%TYPE;
  tOldMoney         	unitholderfundtbl_custom.oldmoney%TYPE;
  tSubMMFFund			NUMBER :=0;
  tAccountType 		UnitholderInfoTbl.UHAccountType%TYPE;
  tParkMoneyApp		FundCustomInfoTbl_Custom.ParkMoneyApp%TYPE;
  --Chandrakanth@UAT/1025 Changes 03-JUN-20 Ends
  PROCEDURE Dbg(p_msg VARCHAR2) IS
    l_Msg VARCHAR2(32767);
	BEGIN
    l_Msg := 'spuhbalancechecks_h_custom ==>' || p_Msg;
    Debug.Pr_Debug('UT', l_Msg);
  END Dbg;

begin
	dbg('At the Start....');
	-- TAO :: Khushi :: GDTA-13782 :: 31-MAR-2025 :: STARTS
	/*
	--Chandrakanth@UAT/1025 Changes 03-JUN-20 Starts
	IF pkgTransactionBll_h_Custom.pkgCalledFromSwift AND iptransactiontype ='03'  THEN
		DBG('Called from swift');
		BEGIN
			SELECT UHAccountType
			INTO tAccountType
			FROM UnitholderInfoTbl
			WHERE UnitHolderID = ipunitholderid;
			DBG('tAccountType '||tAccountType);
			
			SELECT G.MMFFUND , FC.SWITCHOUTAGEPREF,NVL(ParkMoneyApp,'N')
				INTO TMMFFUND , TSWITCHPREF,tParkMoneyApp
			FROM GENERALOPERATINGRULESTBL G, FUNDDEMOGRAPHICSTBL F , FUNDCUSTOMINFOTBL_CUSTOM FC
				WHERE G.FUNDID = ipfundid
				AND G.FUNDID = F.FUNDID
				AND G.RULEEFFECTIVEDATE = F.RULEEFFECTIVEDATE
				AND F.LATESTRULE <> 0
				AND FC.FUNDID = F.FUNDID
				AND FC.RULEEFFECTIVEDATE = F.RULEEFFECTIVEDATE
				AND G.MMFFUND <> 0
				AND FC.FUNDID = ipfundid;
		EXCEPTION
			WHEN NO_DATA_FOUND THEN
				DBG('When No data found');
				TMMFFUND := 0;
				TSWITCHPREF := 'O';
		END;
		
		DBG('TMMFFUND ** IS HERE * ' || TMMFFUND);
		DBG('TSWITCHPREF       *** ' || TSWITCHPREF);
		DBG('tParkMoneyApp       *** ' || tParkMoneyApp);
		
		IF  iptransactionmode IN ('U','P') AND pkgTransactionbll.PKGTXN.V_CONSOLIDATEDTXNTBL.REFTYPE='PS' AND TMMFFUND <> 0 AND tParkMoneyApp='Y' AND tAccountType <> 9  THEN
			dbg('Inside IF....');
			DBG('pkgTransactionBll.pkgTxn.V_CONSOLIDATEDTXNTBL.FundId   *** ' || pkgTransactionBll.pkgTxn.V_CONSOLIDATEDTXNTBL.FundId);
			BEGIN
				SELECT U.NEWMONEY, U.OLDMONEY
				INTO TNEWMONEY, TOLDMONEY
				FROM UNITHOLDERFUNDTBL_CUSTOM U
				WHERE U.UNITHOLDERID = ipUnitholderID
				AND U.FUNDID = ipFundID;
				DBG('NEW MONEY IS **** ' || TNEWMONEY  );
				DBG('OLD MONEY IS **** ' || TOLDMONEY  );
				DBG('UNITS APPLIED *** ' || ipunitsapplied );
			EXCEPTION
				WHEN NO_DATA_FOUND THEN
					dbg('Inside no data found..');
					TNEWMONEY := NULL;
					TOLDMONEY := NULL;
				WHEN OTHERS THEN
					dbg('Inside exception...'||SQLERRM);
					TNEWMONEY := NULL;
					TOLDMONEY := NULL;
			END;	
			
			BEGIN
				SELECT MMFFund
				INTo tSubMMFFund
				FROM GENERALOPERATINGRULESTBL g,Funddemographicstbl f
				WHERE g.Fundid = pkgTransactionBll.pkgTxn.V_CONSOLIDATEDTXNTBL.SubscriptionFundID
				AND g.fundid = f.fundid 
				AND g.RuleEffectiveDate = f.RuleEffectiveDate
				AND F.LatestRule <> 0;
				DBG('tSubMMFFund ' || tSubMMFFund  );
			EXCEPTION
				WHEN NO_DATA_FOUND THEN
					dbg('Inside no data found..');
					tSubMMFFund := NULL;
				WHEN OTHERS THEN
					dbg('Inside exception...'||SQLERRM);
					tSubMMFFund := NULL;
			END;
			IF tSubMMFFund = 0 THEN
				tSwitchPref := 'O';
			END IF;	

			DBG(' tSwitchPref222 '||tSwitchPref);
			IF tSwitchPref = 'O' AND tOldMoney <= 0 THEN
				tSwitchPref := 'N';
			ELSIF 	tSwitchPref = 'N' AND tNewMoney <= 0 THEN
				tSwitchPref := 'O';
			END IF;
			DBG(' Final tSwitchPref is '||tSwitchPref);
			
			IF tSwitchPref = 'O' and ipUnitsApplied > tOldMoney Then
				operror.errorcode     := 'E-MINUHBALOLD';
                operror.description   := 'Insufficient Unit Balance in Old Money.';
                operror.errornumber   := 20333;
                operror.procedurename := 'spuhbalancechecks_h_custom';
                RETURN;
			ELSIF tSwitchPref = 'N' and ipUnitsApplied > tNewMoney Then
				operror.errorcode     := 'E-MINUHBALNEW';
                operror.description   := 'Insufficient Unit Balance in New Money.';
                operror.errornumber   := 20333;
                operror.procedurename := 'spuhbalancechecks_h_custom';
                RETURN;
			END IF;
		END IF;
	END IF;		
	--Chandrakanth@UAT/1025 Changes 03-JUN-20 Ends	
	*/
	-- TAO :: Khushi :: GDTA-13782 :: 31-MAR-2025 :: ENDS
	--Joseph for HSBC upgrade start
	BEGIN
      IF iptransactionnumber IS NOT NULL THEN  --Nagaraju B @HSBC Upgrade on 17_Jun_2016
		SELECT Minmaxcurrency, Minmaxexchangeratesource
		INTO ipValidationCCY, ipValidationExchgRtSrc
		FROM FUNDCUSTOMINFOTBL_CUSTOM
		WHERE FUNDID = ipfundid
		AND RULEEFFECTIVEDATE = (select max(ruleeffectivedate)
								 from funddemographicstbl fdr
								 where fdr.fundid = ipfundid
								 AND fdr.record_stat = 'O'
								 AND once_auth = 'Y'								 
								 And fdr.FundEnabled <> 0
								 AND fdr.ruleeffectivedate <= (select transactiondate
															   from consolidatedtxntbl
															   where transactionnumber = iptransactionnumber));
      --Nagaraju B @HSBC Upgrade Start on 17_Jun_2016
      ELSE 
       dbg('inside iptransactionnumber null ');
       dbg('SI Xtn Date ' ||pkgSIgenerate_h_custom.PkgSITxnDate);
        SELECT Minmaxcurrency, Minmaxexchangeratesource
        INTO ipValidationCCY, ipValidationExchgRtSrc
        FROM FUNDCUSTOMINFOTBL_CUSTOM
        WHERE FUNDID = ipfundid
        AND RULEEFFECTIVEDATE = (select max(ruleeffectivedate)
                     from funddemographicstbl fdr
                     where fdr.fundid = ipfundid
                     AND fdr.record_stat = 'O'
                     AND once_auth = 'Y'
                     And fdr.FundEnabled <> 0
                     AND fdr.ruleeffectivedate <= NVL(pkgSIgenerate_h_custom.PkgSITxnDate,ipAppDate));
      
      END IF;                               
     --Nagaraju B @HSBC Upgrade End  on 17_Jun_2016                              
	EXCEPTION
		WHEN NO_DATA_FOUND THEN
			Dbg('Inside no data found..');
			ipValidationCCY := NULL;
			ipValidationExchgRtSrc := NULL;
		WHEN OTHERS THEN
			Dbg('Inside exception...'||SQLERRM);
			ipValidationCCY := NULL;
			ipValidationExchgRtSrc := NULL;
	END;
	
	--javeed on 30-Dec-2009 For Bermuda Phase1 FCIS6.5.HSBCK3.0 - Minimum Holdings Check validation at transaction level Start
	spCmnCheckClientCtry('BERMUDASPECIFIC', tBERMUDASPECIFIC, ipmoduleid);
	--javeed on 30-Dec-2009 For Bermuda Phase1 FCIS6.5.HSBCK3.0 - Minimum Holdings Check validation at transaction level End
	--Joseph for HSBC upgrade end						     
			
	--Jayita start changes for FCIS6.5 SCF#130
	--if iptransactiontype not in ('03', '04', '05') then
	--Prakash@FCIS6.5 - HSBC/6.5/ITR2/SCF#1 - 16/02/2007 - Start
	--if iptransactiontype not in ('03', '04', '05','06') then
	if iptransactiontype not in ('03', '04', '05', '06', '07') then
		--Prakash@FCIS6.5 - HSBC/6.5/ITR2/SCF#1 - 17/02/2007 - End
		--Jayita end changes for FCIS6.5 SCF#130
		dbg('iptransactiontype: ' || iptransactiontype);
		operror.errorcode := 'I-SUCCESS';
		return;
	end if;
	
    --Joseph for HSBC upgrade start
    --Vazeem@HSBC FCIS6.3 UAT/346 On 27-Nov-2006 Start
    IF ipIncCurrTxn THEN
        tIncCurrTxn := '1';
    ELSE
        tIncCurrTxn := 0;
    END IF;
    --Vazeem@HSBC FCIS6.3 UAT/346 On 27-Nov-2006 End\
    --Joseph for HSBC upgrade end
       
	--Prakash@FCIS6.5 - HSBC/6.5/ITR2/SCF#1 - 17/02/2007 - Start
	If pkAppDate Is Null Then
		Select DateToday Into pkAppDate From SysParamTbl Where FpKey = 'TAMF';
	End If;
	spcmncheckclientctry('NETUNALLOTEDAMT', tnetunallotedamt, ipmoduleid);

	If iptransactiontype = '07' Then
		Select Sum(UnitsApplied)
		  Into pkinflowunits
		  From (Select NVL(Sum(UnitsAlloted), 0) * (-1) AS UnitsApplied
				  From AgeingBlockTxntbl
				 Where LinkTransactionNumber = ipBlockTxnNumber
				 Group by TransactionNumber
				Union
				Select NVL(Sum(NVL(a.UnitsApplied, 0)), 0) * (-1) AS UnitsApplied
				  From consolidatedtxntbl a, TxnDetailsTbl b
				 Where a.transactionNumber = b.TransactionNumber And
				 --FCIS_12.1.0.0.0$HSBCHK_R1 :: IUT R1 :: #1229 :: Jaspreet :: 21-July-2016 :: Start
					   a.transactionNumber <> iptransactionnumber and
				 --FCIS_12.1.0.0.0$HSBCHK_R1 :: IUT R1 :: #1229 :: Jaspreet :: 21-July-2016 :: End	   
					   b.BlockTxnNumber = ipBlockTxnNumber and
					   a.transactiontype = '07' and a.allotedflag = 'N' and
					   nvl(a.oldtransactionnumber, '~') <> a.transactionnumber and
					   a.productid = ipproductid and
					   a.policynumber = ippolicynumber and tnetunallotedamt <> 0 And
					   TransactionDate <= pkAppDate
				);
		If pkinflowunits < ipunitsapplied Then
		  operror.errorcode     := 'E-MINUHBALANCE';
		  operror.description   := 'Insufficient Unit Balance.';
		  operror.errornumber   := 20333;
		  operror.procedurename := 'spuhbalancechecks_h_custom';
		Else
		  operror.errorcode     := 'I-SUCCESS';
		  operror.description   := 'Activity Completed Successfully';
		  operror.errornumber   := 20056;
		  operror.procedurename := 'spuhbalancechecks_h_custom';
		End If;
		Return;
	End If;
	--Prakash@FCIS6.5 - HSBC/6.5/ITR2/SCF#1 - 16/02/2007 - End
	if nvl(tsourceid, '#####') = '#####' then
		select defaultsourceid
		  into tsourceid
		  from defaultstbl
		 where fpkey = ipmoduleid;
	end if;
	pkgtransactiondal.spgetcurrencydetails(ipfbccy, tfundbaseccy, operror);
	if operror.errorcode <> 'I-SUCCESS' then
		dbg('operror.errorcode here in call of pkgtransactiondal.spgetcurrencydetails is: ' ||
		operror.errorcode);
		return;
	end if;
	dbg('At the Start.... Existing Units Valuation....');
	dbg('ipunitholderid@@     = ' || ipunitholderid);
	dbg('ipCif@@= ' || ipCif);
	dbg('ipCifUhFlag@@ = ' || ipCifUhFlag);
	
	---INFLOW SECTION-1
	tAgeingBasedOn := pkgAging.spGetAgeingBasedOn (ipFundID);
	IF tAgeingBasedOn <> 'U' OR (tAgeingBasedOn = 'U' AND UPPER (pkgShortTrade.sfFundDomicile (ipFundID)) = 'OFFSHORE') THEN
		begin
			If Not ipLinktoUnSettledInflows Then
			  If ipCifUhFlag = 'U' Then
				select nvl(sum(unitbalance), 0)
				  into pkinflowunits
				  from unitholderfundtbl
				 where unitholderid = ipunitholderid and fundid = ipfundid and
					   policynumber = ippolicynumber and productid = ipproductid;
			  Elsif ipCifUhFlag = 'C' Then
				select nvl(sum(unitbalance), 0)
				  into pkinflowunits
				  from unitholderfundtbl
				 where cifnumber = ipCif and fundid = ipfundid and
					   policynumber = ippolicynumber and productid = ipproductid;
			   --FCIS_12.4.0.0.0$HSBCHK_R13 - Yogesh :: 27/03/2020 :: Starts
			   ELSE
					Dbg('Inside Else');
			   --FCIS_12.4.0.0.0$HSBCHK_R13 - Yogesh :: 27/03/2020 :: Ends
			  End If;
			Else
			  If ipCifUhFlag = 'U' Then
				select nvl(sum(unitbalance + ProvisionalUnits), 0)
				  into pkinflowunits
				  from unitholderfundtbl
				 where unitholderid = ipunitholderid and fundid = ipfundid and
					   policynumber = ippolicynumber and productid = ipproductid;
			  Elsif ipCifUhFlag = 'C' Then
				select nvl(sum(unitbalance + ProvisionalUnits), 0)
				  into pkinflowunits
				  from unitholderfundtbl
				 where cifnumber = ipCif and fundid = ipfundid and
					   policynumber = ippolicynumber and productid = ipproductid;
			   --FCIS_12.4.0.0.0$HSBCHK_R13 - Yogesh :: 27/03/2020 :: Starts
			   ELSE
					Dbg('Inside Else');
			   --FCIS_12.4.0.0.0$HSBCHK_R13 - Yogesh :: 27/03/2020 :: Ends
			  End If;
			End If;
			--changes done by anuradha for benchmarking - end
		exception
		--Gothandaraman Starts Changes on 10-08-2004 For FCIS5.7-9NT224-ITR1-SCF#59-No Data Found Error on Save in Transfer
			when no_data_found then
			  operror.errorcode     := 'E-NOUHBALANCE';
			  operror.description   := 'Unit Holder does not have any balance';
			  operror.errornumber   := 23173;
			  operror.procedurename := 'spuhbalancechecks_h_custom';
			  operror.tablename     := 'unitholderfundtbl';
			  return;
			  --Gothandaraman Ends Changes on 10-08-2004 For FCIS5.7-9NT224-ITR1-SCF#59-No Data Found Error on Save in Transfer
			when others then
			  operror.errorcode     := 'E-SQLERR';
			  operror.description   := substr(sqlerrm, 1, 255);
			  operror.errornumber   := 20058;
			  operror.procedurename := 'spuhbalancechecks_h_custom';
			  operror.tablename     := 'unitholderfundtbl';
			  return;
		end;
	ELSIF tAgeingBasedOn = 'U' AND UPPER (pkgShortTrade.sfFundDomicile (ipFundID)) = 'ONSHORE' THEN
		Dbg ('Inside UserMntFifo AgeingLogic Flow...');
		BEGIN
			IF NOT ipLinkToUnsettledInflows THEN
				IF ipCIFUHFlag = 'U' THEN
					SELECT 	NVL (SUM (UnitBalance), 0)
					INTO 	pkInflowUnits
					FROM 	UHFundBalanceTbl
					WHERE 	UnitHolderID 		= ipUnitHolderID 
					AND 	FundID 				= ipFundID 
					AND		PolicyNumber 		= ipPolicyNumber 
					AND 	ProductID 			= ipProductID 
					AND 	UnitsClassification = NVL (ipAgeOutPreference, UnitsClassification);

				ELSIF ipCIFUHFlag = 'C' THEN
					SELECT 	NVL (SUM (UnitBalance), 0)
					INTO 	pkInflowUnits
					FROM 	UHFundBalanceTbl
					WHERE 	CIFNumber 			= ipCIF 
					AND 	FundID 				= ipFundID 
					AND		PolicyNumber 		= ipPolicyNumber 
					AND 	ProductID 			= ipProductID 
					AND 	UnitsClassification = NVL (ipAgeOutPreference, UnitsClassification);
				--FCIS_12.4.0.0.0$HSBCHK_R13 - Yogesh :: 27/03/2020 :: Starts
			    ELSE
					Dbg('Inside Else');
			    --FCIS_12.4.0.0.0$HSBCHK_R13 - Yogesh :: 27/03/2020 :: Ends
				END IF;
			ELSE
				IF ipCIFUHFlag = 'U' THEN
					SELECT 	NVL (SUM (UnitBalance + ProvisionalUnits), 0)
					INTO 	pkInflowUnits
					FROM 	UHFundBalanceTbl
					WHERE	UnitHolderID 		= ipUnitHolderID 
					AND 	FundID 				= ipFundID 
					AND		PolicyNumber 		= ipPolicyNumber 
					AND 	ProductID 			= ipProductID 
					AND 	UnitsClassification = NVL (ipAgeOutPreference, UnitsClassification);

				ELSIF ipCIFUHFlag = 'C' THEN
					SELECT 	NVL (SUM (UnitBalance + ProvisionalUnits), 0)
					INTO 	pkInflowUnits
					FROM 	UHFundBalanceTbl
					WHERE 	CIFNumber 			= ipCIF 
					AND 	FundID 				= ipFundID 
					AND		PolicyNumber 		= ipPolicyNumber 
					AND 	ProductID 			= ipProductID 
					AND 	UnitsClassification = NVL (ipAgeOutPreference, UnitsClassification);
				--FCIS_12.4.0.0.0$HSBCHK_R13 - Yogesh :: 27/03/2020 :: Starts
			    ELSE
					Dbg('Inside Else');
			    --FCIS_12.4.0.0.0$HSBCHK_R13 - Yogesh :: 27/03/2020 :: Ends	
				END IF;
			END IF;
			Dbg ('pkInflowUnits  : ' || pkInflowUnits);
		EXCEPTION
			WHEN NO_DATA_FOUND THEN
				opError.ErrorCode     := 'E-NOUHBALANCE';
				opError.Description   := 'Unit Holder does not have any balance';
				opError.ErrorNumber   := 23173;
				opError.ProcedureName := 'spuhbalancechecks_h_custom';
				opError.TableName     := 'UHFUNDBALANCETBL';
				RETURN;
			WHEN OTHERS THEN
				opError.ErrorCode     := 'E-SQLERR';
				opError.Description   := SUBSTR (SQLERRM, 1, 255);
				opError.ErrorNumber   := 20058;
				opError.ProcedureName := 'spuhbalancechecks_h_custom';
				opError.TableName     := 'UHFUNDBALANCETBL';
				RETURN;
		END;
	END IF;
	dbg('Existing Units...' || pkinflowunits);
	--FCIS_12.4.0.0.0$HSBCHK_R5.3 :: Thulasiram S :: IUT 50 :: 04-aug-2019 :: Start
	--PRABHU S : HSBC : TAO : CDSC : 23-AUG-2024 : START
	--If iptransactiontype in ('03', '05' ) 
	IF iptransactiontype IN ('03','04','05') 
	--PRABHU S : HSBC : TAO : CDSC : 23-AUG-2024 : END
		and pkgtxnbll_custom.pkgTxnCustom.v_constxncustom.OUTLOTNUMBER is not null 
	Then
		dbg('pkgtxnbll_custom.pkgTxnCustom.v_constxncustom.OUTLOTNUMBER:: '||pkgtxnbll_custom.pkgTxnCustom.v_constxncustom.OUTLOTNUMBER);  
		Begin
		--CHINMAYA PARAKH :: GDTA-9916 :: HSBC :: TAO :: CDSC :: 04-NOV-2024 :: START
		--PRABHU S : HSBC : TAO : CDSC : 01-AUG-2024 : START
		--IF NVL(PKGTRANSACTIONBLL.PKGTPR.LINKTOUNSETTLEDINFLOWS,0) <> 0 THEN	
		--PRABHU S : HSBC : TAO : CDSC : 01-AUG-2024 : END
		IF NVL(PKGTRANSACTIONBLL.PKGTPR.LINKTOUNSETTLEDINFLOWS,0) <> 0 AND iptransactiontype <> '05' THEN	
		--CHINMAYA PARAKH :: GDTA-9916 :: HSBC :: TAO :: CDSC :: 04-NOV-2024 :: END
			select sum(unitsalloted)
			into  pkinflowunits
			from ageingtbl
			where fundid=ipfundid 
			and unitholderid=ipunitholderid
			--FCIS_14.4.0.0.0$HSBCMINT 21.8:: Sprint6.4 :: GLOBALTA-14245 UAT FIX :: Manish Agrawal :: 30-Jun-2022 :: Starts
			--and transactionnumber in (
			and linktransactionnumber in (
			--FCIS_14.4.0.0.0$HSBCMINT 21.8:: Sprint6.4 :: GLOBALTA-14245 UAT FIX :: Manish Agrawal :: 30-Jun-2022 :: Ends
										select transactionnumber 
										from consolidatedtxntbl_custom 
										where lotnumber=pkgtxnbll_custom.pkgTxnCustom.v_constxncustom.OUTLOTNUMBER 
										or outlotnumber=pkgtxnbll_custom.pkgTxnCustom.v_constxncustom.OUTLOTNUMBER
										or newlotnumber=pkgtxnbll_custom.pkgTxnCustom.v_constxncustom.OUTLOTNUMBER
									   )
			;
		--PRABHU S : HSBC : TAO : CDSC : 01-AUG-2024 : START
		ELSE
			SELECT SUM(unitsalloted)
			INTO  pkinflowunits
			FROM ageingtbl 
			WHERE fundid = ipfundid
			AND unitholderid = ipunitholderid
			AND linktransactionnumber in (
										SELECT c.transactionnumber 
										FROM consolidatedtxntbl_custom c, consolidatedtxntbl b  
										WHERE 
										(c.lotnumber=pkgtxnbll_custom.pkgTxnCustom.v_constxncustom.OUTLOTNUMBER 
										OR c.outlotnumber=pkgtxnbll_custom.pkgTxnCustom.v_constxncustom.OUTLOTNUMBER
										OR c.newlotnumber=pkgtxnbll_custom.pkgTxnCustom.v_constxncustom.OUTLOTNUMBER
										)
										AND c.transactionnumber=b.transactionnumber
										AND NVL(b.PROVISIONALFLAG,'C') = 'C'
										);
		END IF;
		pkinflowunits := NVL(pkinflowunits,0);
		--PRABHU S : HSBC : TAO : CDSC : 01-AUG-2024 : END
		Exception
		  when no_data_found then
			dbg('Inside no data found...');
			pkinflowunits := ipunitsapplied;
		  when others then
			dbg(substr(sqlerrm,0,255));
			pkinflowunits := ipunitsapplied;
		end;
	end if;
	dbg('Existing Units...' || pkinflowunits);
	--FCIS_12.4.0.0.0$HSBCHK_R5.3 :: Thulasiram S :: IUT 50 :: 04-aug-2019 :: End

	--FCIS_12.4.0.0.0$HSBCHK_R13 :: CDSC :: 10FEB2020 :: POOJA YADAV :: STARTS
	SELECT cdscconvoption
	INTO tcdscconvoption
	FROM FUNDCUSTOMINFOTBL_CUSTOM
	WHERE FUNDID=IPFUNDID
	AND RULEEFFECTIVEDATE = (SELECT MAX(RULEEFFECTIVEDATE)
							FROM FUNDCUSTOMINFOTBL_CUSTOM
							WHERE FUNDID =IPFUNDID);
							
	SELECT COUNT(1)
	INTO tPcount
	FROM FUNDDEMOGRAPHICSTBL A , GENERALOPERATINGRULESTBL B
	WHERE A.FUNDID = B.FundID
	AND A.FUNDID = pkgtransactionbll.pkgTxn.v_consolidatedtxntbl.SUBSCRIPTIONFUNDID
	AND A.RULEEFFECTIVEDATE = B.RULEEFFECTIVEDATE
	AND B.CDSCFUND ='N'
	AND A.LATESTRULE <> 0
	AND A.AUTH_STAT ='A';

	IF iptransactiontype = '03' AND tcdscconvoption = 'M'  AND tPcount > 0 THEN -- auto  or mmanual
		DBG('CHECK BALANCE');
		--Debjyoti: HSBC PROD 14.7/UKTA-472 : 25-APR-2023 Starts
		--select sum(unitsalloted)
		select NVL(sum(unitsalloted),0)
		--Debjyoti: HSBC PROD 14.7/UKTA-472 : 25-APR-2023 Ends
		into  pkinflowunits
			from ageingtbl
			where fundid=ipfundid
			and unitholderid=ipunitholderid
			and transactionnumber IN (SELECT A.TRANSACTIONNUMBER
                               FROM CDSCMATURITYDATETBL_CUSTOM A, FUNDDEMOGRAPHICSTBL B ,GENERALOPERATINGRULESTBL C
                               WHERE A.FUNDID = B.FUNDID
                               AND A.FUNDID = C.FUNDID
                               AND B.FUNDID = C.FUNDID
                               AND B.RULEEFFECTIVEDATE = C.RULEEFFECTIVEDATE
                               AND B.LATESTRULE <> 0
                               AND B.RECORD_STAT  = 'O'
							   AND C.CDSCFUND <> 'N'
							   AND A.MATURITYDATE <= pkgtransactionbll.pkgTxn.v_consolidatedtxntbl.TRANSACTIONDATE);
	END IF;
	
	--FCIS_12.4.0.0.0$HSBCHK_R15 :: Avg Cost  :: 24APR2020  :: POOJA YADAV :: STARTS
	DBG('tHOLDINGUNITSINTBC:'||tHOLDINGUNITSINTBC ||'~' ||ipfundid);
	BEGIN 
		SELECT HOLDINGUNITSINTBC
		INTO tHOLDINGUNITSINTBC
		FROM FUNDPREFERENCEHDRTBL_CUSTOM
		WHERE FundID = ipfundid;
		DBG('tHOLDINGUNITSINTBC:'||tHOLDINGUNITSINTBC);

	EXCEPTION
		WHEN NO_DATA_FOUND THEN 
			tHOLDINGUNITSINTBC := 'N';
			DBG('NO REC MAINTAINED');
		WHEN OTHERS THEN 
			DBG('PFFFFTT');
	END;
	DBG('tHOLDINGUNITSINTBC:'||tHOLDINGUNITSINTBC);
	
	
	IF tHOLDINGUNITSINTBC = 'Y' AND  iptransactiontype in ('03', '05' ) THEN 
		--FCIS_12.4.0.0.0$HSBCHK_R18 :: Sanjay Ajit :: Issue 9 :: 28-Oct-2020 :: Starts
		BEGIN 
			Dbg('Before selecting from AVGCOSTRUNNINGBALTBL_CUSTOM');
			Dbg('ipUnitHolderID:'||ipUnitHolderID);
			Dbg('ipFundID:'||ipFundID);
			Dbg('pkgtransactionbll.pkgTxn.v_consolidatedtxntbl.TRANSACTIONCURRENCY:'||pkgtransactionbll.pkgTxn.v_consolidatedtxntbl.TRANSACTIONCURRENCY);
			pkinflowunits := 0;
		--FCIS_12.4.0.0.0$HSBCHK_R18 :: Sanjay Ajit :: Issue 9 :: 28-Oct-2020 :: Ends
			SELECT RUNNINGTOTAL
			INTO pkinflowunits
			FROM AVGCOSTRUNNINGBALTBL_CUSTOM
			WHERE UNITHOLDERID = ipUnitHolderID
			AND FUNDID = ipFundID
			AND transactionccy = pkgtransactionbll.pkgTxn.v_consolidatedtxntbl.TRANSACTIONCURRENCY;
			
			DBG('pkinflowunits: RUNNINGTOTAL'||pkinflowunits);
		--FCIS_12.4.0.0.0$HSBCHK_R18 :: Sanjay Ajit :: Issue 9 :: 28-Oct-2020 :: Starts
			Dbg('After selecting from AVGCOSTRUNNINGBALTBL_CUSTOM');
		EXCEPTION 
			WHEN NO_DATA_FOUND THEN 
				Dbg('in no data found of selecting from AVGCOSTRUNNINGBALTBL_CUSTOM');
				Operror.Errorcode     := 'E-INSUFFUNITBAL';
				Operror.Description   := 'Insufficient Unit Balances';
				Operror.Errornumber   :=  20060;
				Operror.Procedurename := 'spuhbalancechecks_h_custom.';
				Operror.Tablename     := 'AVGCOSTRUNNINGBALTBL_CUSTOM';
				RETURN;
			WHEN OTHERS THEN 
				Dbg('in others of selecting from AVGCOSTRUNNINGBALTBL_CUSTOM');
				Dbg('DBMS_UTILITY.FORMAT_ERROR_BACKTRACE: '||DBMS_UTILITY.FORMAT_ERROR_BACKTRACE);
				Dbg('DBMS_UTILITY.FORMAT_ERROR_STACK: '||DBMS_UTILITY.FORMAT_ERROR_STACK);
				Operror.Errorcode     := 'E-INSUFFUNITBAL';
				Operror.Description   := 'Insufficient Unit Balances';
				Operror.Errornumber   :=  20060;
				Operror.Procedurename := 'spuhbalancechecks_h_custom.';
				Operror.Tablename     := 'AVGCOSTRUNNINGBALTBL_CUSTOM';
				RETURN;
		END;
		--FCIS_12.4.0.0.0$HSBCHK_R18 :: Sanjay Ajit :: Issue 9 :: 28-Oct-2020 :: Ends
	END IF;
	
	--FCIS_12.4.0.0.0$HSBCHK_R15 :: Avg Cost :: 24APR2020 :: POOJA YADAV :: ENDS
	--Joseph for HSBC upgrade start
	--Vazeem@HSBC FCIS6.5 UAT/2806 Start
	--Inflow value should be calculated irrespective of minimum balance type since it is used to find opNetBal
	--if ipminimumbalancetype = 'A' then
	--Vazeem@HSBC FCIS6.5 UAT/2806 End
	--Vazeem@HSBC FCIS6.5 UAT/1113 Start
	--This change is made coz, down while calculating the value of outflow, baseprice is used.
	BEGIN
		SELECT transactionbaseprice
		INTO pkdeclarednav
		FROM fundpricedetailtbl
		WHERE fundid = ipfundid
		AND effectivedate = (SELECT effectivedate
							  FROM fundpricehdrtbl
							 WHERE fundid = ipfundid
							   AND auth_stat = 'A'
							   AND latestprice <> 0)
		AND auth_stat = 'A'
		AND transactiontype = iptransactiontype
		--javeed on 30-Dec-2009 For Bermuda Phase1 FCIS6.5.HSBCK3.0 - Minimum Holdings Check validation at transaction level Start          
		AND tBERMUDASPECIFIC = 0;
		--javeed on 30-Dec-2009 For Bermuda Phase1 FCIS6.5.HSBCK3.0 - Minimum Holdings Check validation at transaction level END          
		Dbg('base price obtained here:' || pkdeclarednav);
    EXCEPTION
        --Vazeem@HSBC FCIS6.5 UAT/1113 End
        WHEN NO_DATA_FOUND THEN
        --Joseph for HSBC upgrade end   
		
			begin
			  select declarednav
				into pkdeclarednav
				from fundpricehdrtbl
			   where fundid = ipfundid and AUTH_STAT = 'A' and latestprice <> 0;
			exception
			  when others then
				operror.errorcode     := 'E-NOPRICE';
				operror.description   := 'Price Not Available';
				operror.errornumber   := 20058;
				operror.procedurename := 'spuhbalancechecks_h_custom';
				operror.tablename     := 'fundpricehdrtbl';
				return;
			end;
    END;--Joseph for HSBC upgrade added
    --FCIS_12.4.0.0.0$HSBCUKTA-Sprint14::UKTA_6996 and 7068::Bikrant Amrit:: 09-May-2019 :: Starts
	IF utpks_utdolt_custom.PkgPrvYrUnits IS NOT NULL THEN
		dbg('Called from UTDOLT for validation so units are overridden to previous year units');
		dbg('utpks_utdolt_custom.PkgPrvYrUnits'||utpks_utdolt_custom.PkgPrvYrUnits);
		pkinflowunits := utpks_utdolt_custom.PkgPrvYrUnits;
		dbg('new pkinflowunits = '||pkinflowunits);
	END IF;
	IF utpks_utdolt_custom.PkgPrvYrAmount IS NOT NULL THEN
		dbg('hey its working');
		dbg('utpks_utdolt_custom.PkgPrvYrAmount'||utpks_utdolt_custom.PkgPrvYrAmount);
	  	--pkinflowvalue := utpks_utdolt_custom.PkgPrvYrAmount;
	END IF;
    --FCIS_12.4.0.0.0$HSBCUKTA-Sprint14::UKTA_6996 and 7068::Bikrant Amrit:: 09-May-2019 :: Ends
    pkinflowvalue := pkinflowunits * pkdeclarednav;
    spcmnround(pkinflowvalue,
               tfundbaseccy.roundofftruncate,
               tfundbaseccy.noofdecimals,
               null,
               operror.errorcode,
               operror.description,
               operror.errornumber,
               operror.procedurename,
               pkinflowvalue);
	--Joseph for HSBC upgrade start
    --end if;--if ipminimumbalancetype = 'A' then    --Vazeem@HSBC FCIS6.5 UAT/2806
	--Joseph for HSBC upgrade end
  /***
  ______________________________________________________________________________________________________________________
  ***/
  ---INFLOW SECTION-1
  dbg('Existing Units Value...' || pkinflowvalue);
  /***
  ______________________________________________________________________________________________________________________
  ***/
  --Balki - FCIS 6.2 ITR2 - SCF#4 Start
  --For AutoRedemption the existing txns should be checked. The same applies for netunallotedamt is true.
  If ipautoredemptionallowed = 0 and tnetunallotedamt = 0 Then
    opNetUnits            := pkinflowunits;
    opNetBal              := pkinflowvalue;
    operror.errorcode     := 'I-SUCCESS';
    operror.description   := 'Activity Completed Successfully';
    operror.errornumber   := 20056;
    operror.procedurename := 'spuhbalancechecks_h_custom';
    --Balki/Jegadeesh - K-Asset Retro - Internal fix - 20/Sep/2006 - Start
    return;
    --Balki/Jegadeesh - K-Asset Retro - Internal fix - 20/Sep/2006 - End
  End If;
  --Balki - FCIS 6.2 ITR2 - SCF#4 End
  ---OUTFLOW SECTION
  dbg('At the Start.... OUTFLOW SECTION...');
  dbg('ipunitholderid   = ' || ipunitholderid);
  dbg('ipCif    = ' || ipCif);
  dbg('ipCifUhFlag = ' || ipCifUhFlag);
  dbg('ipfundid         = ' || ipfundid);
  --retro done by PIYUSH 08/12/2008 (Girish.D FCIS8.3 BM changes #31 on 31/Oct/2008, added if else condition for ipCifUhFlag = 'U')
  BEGIN
    SELECT 	TO_NUMBER (ParamText)
    INTO 	tFluctuationPercent
    FROM 	ParamsTbl 
    WHERE 	ParamCode 		= 'FLUCTUATIONPERCENT' 
    AND 	ParamLanguage 	= pkgGlobal.Language;
  EXCEPTION 
  	WHEN NO_DATA_FOUND THEN
  		tFluctuationPercent := 0;
  	WHEN OTHERS THEN
		Dbg ('Failed in selecting FluctuationPercent..');
		tFluctuationPercent := 0;
  END;
  --FCIS_12.4.0.0.0$HSBCUKTA_R6-Sprint13:: UKTA-7594 :: Bikrant Amrit :: 22-Apr-2019 ::Starts
  BEGIN
  	SELECT AMCID 
  	INTO TAMCID
  	FROM FUNDDEMOGRAPHICSTBL 
  	WHERE FUNDID  = ipFundID
	AND LatestRule <> 0
	AND Record_Stat = 'O'
	AND Once_AUth = 'Y';
  EXCEPTION
  	WHEN NO_DATA_FOUND THEN
		TAMCID := NULL;
  	WHEN OTHERS THEN
  		TAMCID := NULL;
  END;
  IF TAMCID IS NOT NULL THEN
	dbg('inside Client countryAMC Check');
	pkgClientCtryAMC_Custom.spCmnCheckClientCtryAMC('FLUCPERREQ',TAMCID,TUKSPECIFIC);
	dbg('TAMCID==>'||TAMCID);
	dbg('TUKSPECIFIC==>'||TUKSPECIFIC);
  END IF;
  IF TUKSPECIFIC <> 0 THEN 
	dbg('since TUKSPECIFIC is <> 0 so making tFluctuationPercent = 0');
	tFluctuationPercent := 0;
  END IF;
  --FCIS_12.4.0.0.0$HSBCUKTA_R6-Sprint13:: UKTA-7594 :: Bikrant Amrit :: 22-Apr-2019 ::Ends
  Dbg ('tFluctuationPercent  : ' || tFluctuationPercent);
  --FCIS_12.4.0.0.0$HSBCHK_R10.4 - Keerthi :: Static Data :: changes Starts
  --If this is called from spFmgGenSwioldnewmny_h_Custom, then we dont have to check for balances
  --otherwise it will pick the original transaction created and pkoutflowunits becomes double the expected value
  --IF ipCifUhFlag = 'U' THEN
  IF ipCifUhFlag = 'U' AND NOT pkgbulkauthorize_h_custom.pkg_SecTxnFlag THEN
  --FCIS_12.4.0.0.0$HSBCHK_R10.4 - Keerthi :: Static Data :: changes Ends
    for eachrec in ( --Soumyakant Starts change on 23-08-2005 for FCIS6.1 - 9NT331 - HDFC/PWT/V 22
                    --FCIS 6.2 ITR 2 SCF NO : 8 by Jai Mohan on 22-FEB-2006 - Start
                    --Select UnitHolderid, FundId, AmountApplied,UnitsApplied, TransactionMode, TransactionType, TransactionDate
                    Select UnitHolderid,
                            FundId,
                            NVL(AmountApplied, 0) AS AmountApplied,
                            NVL(UnitsApplied, 0) AS UnitsApplied,
                            TransactionMode,
                            TransactionType,
                            TransactionDate
                    --FCIS 6.2 ITR 2 SCF NO : 8 by Jai Mohan on 22-FEB-2006 - End
                    --select *
                    --Soumyakant Ends change on 23-08-2005 for FCIS6.1 - 9NT331 - HDFC/PWT/V 22
                    from consolidatedtxntbl a, TxnDetailsTbl b
                    --Jayita Start changes for FCIS 6.3 for HDFC Requirement 3.3
					where (unitholderid = ipunitholderid and
                           ipCifUhFlag = 'U')
                          --Jayita End changes for FCIS 6.3 for HDFC Requirement 3.3
                           and fundid = ipfundid
                          --Jayita start changes for FCIS6.5 ITR1 SCF#130
                          --and transactiontype in ('03', '04', '05')
                           and transactiontype in ('03', '04', '05', '06')
                          --Jayita end changes for FCIS6.5 ITR1 SCF#130
                           and allotedflag = 'N'
                          --start Bhaskar Akkubhotlu Added this for FCIS 5.7 ITR1 SCF#71 on 9th Aug 2004.
                           and nvl(oldtransactionnumber, '~') <> a.transactionnumber
                          --end Bhaskar Akkubhotlu Added this for FCIS 5.7 ITR1 SCF#71 on 9th Aug 2004.
                          --fcis 6.2 changes starts
                           and productid = ipproductid and
						   --Joseph for HSBC upgrade start
						   --(transactionnumber <> iptransactionnumber OR iptransactionnumber IS NULL) AND--9NT1588_FCIS_12.0.1.0.0_SUPPORT_SFR1#17972635
						   --a.transactionnumber <> Decode(tIncCurrTxn, '1', NVL(iptransactionnumber, '~'), '~') AND --Vazeem@HSBC FCIS6.3 UAT/346 On 27-Nov-2006
						   a.transactionnumber <> CASE tIncCurrTxn When '1' Then NVL(iptransactionnumber, '~') Else '~' END AND 
						   --Joseph for HSBC upgrade end
                           policynumber = ippolicynumber
                          --Prakash@FCIS6.5 - HSBC/6.5/ITR2/SCF#1 - 17/02/2007 - Start
                           And TransactionDate <= pkAppDate
                    AND		a.TransactionNumber 			= b.TransactionNumber
					AND		(a.TransactionNumber 			<> ipTransactionNumber OR ipTransactionNumber IS NULL) -- karthik 28/jun/2017 update for HSBC R4
					--Tarun Kernel 3-16711218291 Retro 31-Jan-2018 Start
					--AND		NVL (ipAgeOutPreference,'~')	= NVL (b.UnitsClassification,'~')
					AND NVL(B.AGEOUTPREFERENCE,'~') = NVL(IPAGEOUTPREFERENCE,'~')
					--Tarun Kernel 3-16711218291 Retro 31-Jan-2018 End
					AND 	tNetUnallotedAmt 				<> 0 
					--FCIS_12.4.0.0.0$HSBCHK_R5.3 :: Thulasiram S :: IUT 50 :: 04-aug-2019 :: Start
					AND NVL(pkgtxnbll_custom.pkgTxnCustom.v_constxncustom.OUTLOTNUMBER,'~') =  (
										select NVL(outlotnumber,'~')
										from consolidatedtxntbl_custom 
										where transactionnumber = a.transactionNumber
									   )
					--FCIS_12.4.0.0.0$HSBCHK_R5.3 :: Thulasiram S :: IUT 50 :: 04-aug-2019 :: End
					--KAMAL@HSBC PROD/HSSIS-21209 Changes 09-June-2021 STARTS
					--This part of code is not required as it is blocking the unalloted txn to be picked up
					--user is not able to redeem the units
					--AND NVL(tcdscconvoption,'~') = NVL('M','~')
					--KAMAL@HSBC PROD/HSSIS-21209 Changes 09-June-2021 Ends
					--FCIS_12.4.0.0.0$HSBCUKTA_R6-Sprint15:: UKTA-8794 :: Bikrant Amrit :: 22-MAY-2019 ::Starts
					--added not to consider current year transfer out txn when doing previous year transfer out
					AND NOT EXISTS (SELECT 1 FROM ONELEGGEDTRANSFERTBL O 
									WHERE (O.UNITHOLDERID = ipunitholderid AND utpks_utdolt_custom.PkgPrvYrUnits IS NOT NULL)
									AND A.REFERENCENUMBER = O.REFERENCENO 
									AND O.TRANSFERTYPE = 'OT'
									AND O.TRANSFEROPTION = 'CY'
									AND O.AUTH_STAT = 'A'
									AND EXISTS (SELECT 1 FROM ONELEGGEDTRFRDETAILSTBL OD
												WHERE O.REFERENCENO = OD.REFERENCENO
												AND OD.FUNDID = ipfundid)
									)
					--FCIS_12.4.0.0.0$HSBCUKTA_R6-Sprint15:: UKTA-8794 :: Bikrant Amrit :: 22-MAY-2019 ::Ends
					-- TAO HSBC :: GDTA-14600 ROLLBACK GDTA-6785 :: PAVINI JAIN :: 01-APR-2025 :: Starts
					--FCIS_14.7.0.3.0$HSBCMINT :: PROD :: GDTA-6785 :: STP Insufficient holdings issue  :: 23-Aug-24 :: Starts
					--When multiple transactions are uploaded in the same file, system doesn't consider the other transactions for balance check
					--Txns will be inseted into PARALLELBULKOUTFLTXNTBL_CUSTOM to address this issue
					/*
					UNION All
					SELECT  par.UnitHolderid,
							par.FundId,
							NVL(par.AmountApplied, 0) AS AmountApplied,
							NVL(par.UnitsApplied, 0) AS UnitsApplied,
							par.TransactionMode,
							par.TransactionType,
							par.TransactionDate
						FROM PARALLELBULKOUTFLTXNTBL_CUSTOM par
						WHERE (par.unitholderid = ipunitholderid AND ipCifUhFlag = 'U')
						AND par.fundid = ipfundid
						AND par.transactiontype in ('03', '04', '05', '06')	
						AND NOT EXISTS (SELECT 1
										  FROM consolidatedtxntbl cons
										  WHERE cons.TransactionNumber = par.TransactionNumber
										)
					*/
					--FCIS_14.7.0.3.0$HSBCMINT :: PROD :: GDTA-6785 :: STP Insufficient holdings issue  :: 23-Aug-24 :: Ends		
					-- TAO HSBC :: GDTA-14600 ROLLBACK GDTA-6785 :: PAVINI JAIN :: 01-APR-2025 :: Ends
                    order by transactiontype) loop
      dbg('eachrec.UnitHolderid: ' || eachrec.UnitHolderid);
      dbg('eachrec.FundId: ' || eachrec.FundId);
      dbg('eachrec.AmountApplied: ' || eachrec.AmountApplied);
      dbg('eachrec.UnitsApplied: ' || eachrec.UnitsApplied);
      dbg('eachrec.TransactionMode: ' || eachrec.TransactionMode);
      dbg('eachrec.TransactionType: ' || eachrec.TransactionType);
      dbg('eachrec.TransactionDate: ' || eachrec.TransactionDate);
      if Nvl(ttemptxntype, '~') <> eachrec.transactiontype then
        ttemptxntype := eachrec.transactiontype;
        begin
          select transactionbaseprice
            into pkoutbaseprice
            from fundpricedetailtbl
           where fundid = ipfundid and
                 effectivedate =
                 (select effectivedate
                    from fundpricehdrtbl
                   where fundid = ipfundid and AUTH_STAT = 'A' and
                         latestprice <> 0) and AUTH_STAT = 'A' and
                 transactiontype = ttemptxntype;
        exception
          --Retro Done By Rakhi for FCIS v9.0 09-09-2009--Jithin@Mashreq FCIS8.3 Mashreq.1 UAT/78 27-May-2009 - Start
          WHEN NO_DATA_FOUND THEN
            begin
              select declarednav
                into pkoutbaseprice
                from fundpricehdrtbl
               where fundid = ipfundid and auth_stat = 'A' and
                     latestprice <> 0;
            exception
              --Retro Done By Rakhi for FCIS v9.0 09-09-2009--Jithin@Mashreq FCIS8.3 Mashreq.1 UAT/78 27-May-2009 - End
              when others then
                operror.errorcode     := 'E-NOPRICE';
                operror.description   := 'Price Not Available';
                operror.errornumber   := 20058;
                operror.procedurename := 'spuhbalancechecks_h_custom';
                operror.tablename     := 'fundpricehdrtbl';
                return;
            end; --Jithin@Mashreq FCIS8.3 Mashreq.1 UAT/78 27-May-2009
        end;
      end if;
      dbg('iptransactionmode = ' || iptransactionmode);
      if iptransactionmode = 'A' then
        --start Bhaskar Akkubhotlu Added else part for FCIS 5.7 ITR1 SCF#71 on 9th Aug 2004.
        dbg('eachrec.amountapplied = ' || eachrec.amountapplied);
        dbg('eachrec.unitsapplied = ' || eachrec.unitsapplied);
        dbg('pkoutflowvalue = ' || pkoutflowvalue);
        if nvl(eachrec.amountapplied, 0) <> 0 then
          pkoutflowvalue := pkoutflowvalue + eachrec.amountapplied;
          -- ttempunits     := eachrec.amountapplied / pkoutbaseprice;
          tTempUnits := EachRec.AmountApplied / (pkOutBasePrice * (1 - (tFluctuationPercent / 100)));
          spcmnround(ttempunits,
                     iproundruleunits,
                     ipdecimalsforunits,
                     null,
                     operror.errorcode,
                     operror.description,
                     operror.errornumber,
                     operror.procedurename,
                     ttempunits);
          pkoutflowunits := pkoutflowunits + ttempunits;
        else
          pkoutflowunits := pkoutflowunits + eachrec.unitsapplied;
          ttempamount    := eachrec.unitsapplied * pkoutbaseprice;
          spcmnround(ttempamount,
                     tfundbaseccy.roundofftruncate,
                     tfundbaseccy.noofdecimals,
                     null,
                     operror.errorcode,
                     operror.description,
                     operror.errornumber,
                     operror.procedurename,
                     ttempamount);
          pkoutflowvalue := pkoutflowvalue + ttempamount;
        end if;
        dbg('pkoutflowvalue = ' || pkoutflowvalue);
        dbg('pkoutflowunits = ' || pkoutflowunits);
        --end Bhaskar Akkubhotlu Added else part for FCIS 5.7 ITR1 SCF#71 on 9th Aug 2004.
      else
        --start Bhaskar Akkubhotlu Added else part for FCIS 5.7 ITR1 SCF#71 on 9th Aug 2004.
        dbg('eachrec.amountapplied = ' || eachrec.amountapplied);
        dbg('eachrec.unitsapplied = ' || eachrec.unitsapplied);
        if nvl(eachrec.unitsapplied, 0) <> 0 then
          pkoutflowunits := pkoutflowunits + eachrec.unitsapplied;
          ttempamount    := eachrec.unitsapplied * pkoutbaseprice;
          spcmnround(ttempamount,
                     tfundbaseccy.roundofftruncate,
                     tfundbaseccy.noofdecimals,
                     null,
                     operror.errorcode,
                     operror.description,
                     operror.errornumber,
                     operror.procedurename,
                     ttempamount);
          pkoutflowvalue := pkoutflowvalue + ttempamount;
        else
          pkoutflowvalue := pkoutflowvalue + eachrec.amountapplied;
          --Kernel 12.4.0.4.0 Retro 26-Feb-2018 Start
          --ttempunits     := eachrec.amountapplied / pkoutbaseprice;
          ttempunits     := eachrec.amountapplied / (pkoutbaseprice * ( 1 - (TFLUCTUATIONPERCENT/100)));
          DBG('ttempunits :'||TTEMPUNITS);
          --Kernel 12.4.0.4.0 Retro 26-Feb-2018 End
          spcmnround(ttempunits,
                     iproundruleunits,
                     ipdecimalsforunits,
                     null,
                     operror.errorcode,
                     operror.description,
                     operror.errornumber,
                     operror.procedurename,
                     ttempunits);
          pkoutflowunits := pkoutflowunits + ttempunits;
        end if;
        dbg('pkoutflowvalue = ' || pkoutflowvalue);
        dbg('pkoutflowunits = ' || pkoutflowunits);
        --end Bhaskar Akkubhotlu Added else part for FCIS 5.7 ITR1 SCF#71 on 9th Aug 2004.
      end if; --iptransactionmode = 'A'
    end loop;
    --retro done by PIYUSH 08/12/2008 (Girish.D FCIS8.3 BM changes #31 on 31/Oct/2008, added if else condition for ipCifUhFlag = 'C')
  ELSE
    --IF ipCifUhFlag <> 'U'
    for eachrec in ( --Soumyakant Starts change on 23-08-2005 for FCIS6.1 - 9NT331 - HDFC/PWT/V 22
                    --FCIS 6.2 ITR 2 SCF NO : 8 by Jai Mohan on 22-FEB-2006 - Start
                    --Select UnitHolderid, FundId, AmountApplied,UnitsApplied, TransactionMode, TransactionType, TransactionDate
                    Select UnitHolderid,
                            FundId,
                            NVL(AmountApplied, 0) AS AmountApplied,
                            NVL(UnitsApplied, 0) AS UnitsApplied,
                            TransactionMode,
                            TransactionType,
                            TransactionDate
                    --FCIS 6.2 ITR 2 SCF NO : 8 by Jai Mohan on 22-FEB-2006 - End
                    --select *
                    --Soumyakant Ends change on 23-08-2005 for FCIS6.1 - 9NT331 - HDFC/PWT/V 22
                    from consolidatedtxntbl a, TxnDetailsTbl b
                    --Jayita Start changes for FCIS 6.3 for HDFC Requirement 3.3
                    where (Cifnumber = ipCif and ipCifUhFlag = 'C')
                          --Jayita End changes for FCIS 6.3 for HDFC Requirement 3.3
                           and fundid = ipfundid
                          --Jayita start changes for FCIS6.5 ITR1 SCF#130
                          --and transactiontype in ('03', '04', '05')
                           and transactiontype in ('03', '04', '05', '06')
                          --Jayita end changes for FCIS6.5 ITR1 SCF#130
                           and allotedflag = 'N'
                          --start Bhaskar Akkubhotlu Added this for FCIS 5.7 ITR1 SCF#71 on 9th Aug 2004.
                           and nvl(oldtransactionnumber, '~') <> a.transactionnumber
                          --end Bhaskar Akkubhotlu Added this for FCIS 5.7 ITR1 SCF#71 on 9th Aug 2004.
                          --fcis 6.2 changes starts
                           and productid = ipproductid and
                           policynumber = ippolicynumber						   
						   --Joseph for HSBC upgrade start
						   --and (transactionnumber <> iptransactionnumber OR iptransactionnumber IS NULL)--9NT1588_FCIS_12.0.1.0.0_SUPPORT_SFR1#17972635
						   --AND a.transactionnumber <> Decode(tIncCurrTxn, '1', NVL(iptransactionnumber, '~'), '~') --Vazeem@HSBC FCIS6.3 UAT/346 On 27-Nov-2006
						   AND a.transactionnumber <> CASE tIncCurrTxn WHEN '1' THEN NVL(iptransactionnumber, '~') ELSE '~' END
						   --Joseph for HSBC upgrade end
                          --Prakash@FCIS6.5 - HSBC/6.5/ITR2/SCF#1 - 17/02/2007 - Start
                           And TransactionDate <= pkAppDate
                    AND		a.TransactionNumber 			= b.TransactionNumber
					AND		(a.TransactionNumber 			<> ipTransactionNumber OR ipTransactionNumber IS NULL)
					--Tarun Kernel 3-16711218291 Retro 31-Jan-2018 Start
					--AND		NVL (ipAgeOutPreference,'~')	= NVL (b.UnitsClassification,'~')
					AND NVL(B.AGEOUTPREFERENCE,'~') = NVL(IPAGEOUTPREFERENCE,'~')
					--Tarun Kernel 3-16711218291 Retro 31-Jan-2018 End
					AND 	tNetUnallotedAmt 				<> 0 
					-- TAO HSBC :: GDTA-14600 ROLLBACK GDTA-6785 :: PAVINI JAIN :: 01-APR-2025 :: Starts
					--FCIS_14.7.0.3.0$HSBCMINT :: PROD :: GDTA-6785 :: STP Insufficient holdings issue  :: 23-Aug-24 :: Starts
					/*
					UNION All					
					SELECT  par.UnitHolderid,
							par.FundId,
							NVL(par.AmountApplied, 0) AS AmountApplied,
							NVL(par.UnitsApplied, 0) AS UnitsApplied,
							par.TransactionMode,
							par.TransactionType,
							par.TransactionDate
						FROM PARALLELBULKOUTFLTXNTBL_CUSTOM par
						WHERE (par.Cifnumber = ipCif AND ipCifUhFlag = 'U')
						AND par.fundid = ipfundid
						AND par.transactiontype IN ('03', '04', '05', '06')	
						AND NOT EXISTS (SELECT 1
										  FROM consolidatedtxntbl cons
										  WHERE cons.TransactionNumber = par.TransactionNumber
										)
					*/
					--FCIS_14.7.0.3.0$HSBCMINT :: PROD :: GDTA-6785 :: STP Insufficient holdings issue  :: 23-Aug-24 :: Ends
					-- TAO HSBC :: GDTA-14600 ROLLBACK GDTA-6785 :: PAVINI JAIN :: 01-APR-2025 :: Ends
                    order by transactiontype) loop
      dbg('eachrec.UnitHolderid: ' || eachrec.UnitHolderid);
      dbg('eachrec.FundId: ' || eachrec.FundId);
      dbg('eachrec.AmountApplied: ' || eachrec.AmountApplied);
      dbg('eachrec.UnitsApplied: ' || eachrec.UnitsApplied);
      dbg('eachrec.TransactionMode: ' || eachrec.TransactionMode);
      dbg('eachrec.TransactionType: ' || eachrec.TransactionType);
      dbg('eachrec.TransactionDate: ' || eachrec.TransactionDate);
      if Nvl(ttemptxntype, '~') <> eachrec.transactiontype then
        ttemptxntype := eachrec.transactiontype;
        begin
          select transactionbaseprice
            into pkoutbaseprice
            from fundpricedetailtbl
           where fundid = ipfundid and
                 effectivedate =
                 (select effectivedate
                    from fundpricehdrtbl
                   where fundid = ipfundid and AUTH_STAT = 'A' and
                         latestprice <> 0) and AUTH_STAT = 'A' and
                 transactiontype = ttemptxntype;
        exception
          when others then
            operror.errorcode     := 'E-NOPRICE';
            operror.description   := 'Price Not Available';
            operror.errornumber   := 20058;
            operror.procedurename := 'spuhbalancechecks_h_custom';
            operror.tablename     := 'fundpricehdrtbl';
            return;
        end;
      end if;
      dbg('iptransactionmode = ' || iptransactionmode);
      if iptransactionmode = 'A' then
        --start Bhaskar Akkubhotlu Added else part for FCIS 5.7 ITR1 SCF#71 on 9th Aug 2004.
        dbg('eachrec.amountapplied = ' || eachrec.amountapplied);
        dbg('eachrec.unitsapplied = ' || eachrec.unitsapplied);
        dbg('pkoutflowvalue = ' || pkoutflowvalue);
        if nvl(eachrec.amountapplied, 0) <> 0 then
          pkoutflowvalue := pkoutflowvalue + eachrec.amountapplied;
          -- ttempunits     := eachrec.amountapplied / pkoutbaseprice;
          --Tarun Kernel 3-16711218291 Retro 31-Jan-2018 Start
          --tTempUnits := EachRec.AmountApplied / (pkOutBasePrice * (1 + (tFluctuationPercent / 100)));
          tTempUnits := EachRec.AmountApplied / (pkOutBasePrice * (1 - (tFluctuationPercent / 100)));
          --Tarun Kernel 3-16711218291 Retro 31-Jan-2018 End
          --Joseph for HSBC upgrade start
			--Sankha@GSUPP FCIS 6.5 PROD/4352 Changes on 11-Jul-2013 START
			/*
			spcmnround(ttempunits,
					   iproundruleunits,
					   ipdecimalsforunits,
					   NULL,
					   operror.errorcode,
					   operror.description,
					   operror.errornumber,
					   operror.procedurename,
					   ttempunits);
			*/
			--Sankha@GSUPP FCIS 6.5 PROD/4352 Changes on 11-Jul-2013 END
		  --Joseph for HSBC upgrade end
          pkoutflowunits := pkoutflowunits + ttempunits;
        else
          pkoutflowunits := pkoutflowunits + eachrec.unitsapplied;
          ttempamount    := eachrec.unitsapplied * pkoutbaseprice;
			--Joseph for HSBC upgrade start
				--Sankha@GSUPP FCIS 6.5 PROD/4352 Changes on 11-Jul-2013 START
				/*
				spcmnround(ttempamount,
						   tfundbaseccy.roundofftruncate,
						   tfundbaseccy.noofdecimals,
						   NULL,
						   operror.errorcode,
						   operror.description,
						   operror.errornumber,
						   operror.procedurename,
						   ttempamount);
				*/
				--Sankha@GSUPP FCIS 6.5 PROD/4352 Changes on 11-Jul-2013 END
			--Joseph for HSBC upgrade end
          pkoutflowvalue := pkoutflowvalue + ttempamount;
        end if;
        dbg('pkoutflowvalue = ' || pkoutflowvalue);
        dbg('pkoutflowunits = ' || pkoutflowunits);
        --end Bhaskar Akkubhotlu Added else part for FCIS 5.7 ITR1 SCF#71 on 9th Aug 2004.
      else
        --start Bhaskar Akkubhotlu Added else part for FCIS 5.7 ITR1 SCF#71 on 9th Aug 2004.
        dbg('eachrec.amountapplied = ' || eachrec.amountapplied);
        dbg('eachrec.unitsapplied = ' || eachrec.unitsapplied);
        if nvl(eachrec.unitsapplied, 0) <> 0 then
          pkoutflowunits := pkoutflowunits + eachrec.unitsapplied;
          ttempamount    := eachrec.unitsapplied * pkoutbaseprice;
			--Joseph start
                --Sankha@GSUPP FCIS 6.5 PROD/4352 Changes on 11-Jul-2013 START
                /*
                spcmnround(ttempamount,
                           tfundbaseccy.roundofftruncate,
                           tfundbaseccy.noofdecimals,
                           NULL,
                           operror.errorcode,
                           operror.description,
                           operror.errornumber,
                           operror.procedurename,
                           ttempamount);
                */
                --Sankha@GSUPP FCIS 6.5 PROD/4352 Changes on 11-Jul-2013 END
			--Joseph for HSBC upgrade end
          pkoutflowvalue := pkoutflowvalue + ttempamount;
        else
          pkoutflowvalue := pkoutflowvalue + eachrec.amountapplied;
          --Kernel 12.4.0.4.0 Retro 26-Feb-2018 Start
          --ttempunits     := eachrec.amountapplied / pkoutbaseprice;
          ttempunits     := eachrec.amountapplied / (pkoutbaseprice * ( 1 - (TFLUCTUATIONPERCENT/100)));
          DBG('ttempunits :'||TTEMPUNITS);
          --Kernel 12.4.0.4.0 Retro 26-Feb-2018 End
          
			--Joseph for HSBC upgrade start
                --Sankha@GSUPP FCIS 6.5 PROD/4352 Changes on 11-Jul-2013 START
                /*
                spcmnround(ttempunits,
                           iproundruleunits,
                           ipdecimalsforunits,
                           NULL,
                           operror.errorcode,
                           operror.description,
                           operror.errornumber,
                           operror.procedurename,
                           ttempunits);
                */
                --Sankha@GSUPP FCIS 6.5 PROD/4352 Changes on 11-Jul-2013 END
			--Joseph for HSBC upgrade end
          pkoutflowunits := pkoutflowunits + ttempunits;
        end if;
        dbg('pkoutflowvalue = ' || pkoutflowvalue);
        dbg('pkoutflowunits = ' || pkoutflowunits);
        --end Bhaskar Akkubhotlu Added else part for FCIS 5.7 ITR1 SCF#71 on 9th Aug 2004.
      end if; --iptransactionmode = 'A'
    end loop;
  END IF; --end if of ipCifUhFlag = 'U'
  --start Bhaskar Akkubhotlu Added this for AJF/PWT/017 on 20th July 2004.
  begin
    select transactionbaseprice
      into pkoutbaseprice
      from fundpricedetailtbl
     where fundid = ipfundid and
           effectivedate = (select effectivedate
                              from fundpricehdrtbl
                             where fundid = ipfundid and AUTH_STAT = 'A' and
                                   latestprice <> 0) and AUTH_STAT = 'A' and
           transactiontype = iptransactiontype;
    dbg('pkoutbaseprice ...' || pkoutbaseprice);
  exception
    --Retro Done By Rakhi for FCIS 9.0 09-09-2009--Jithin@Mashreq FCIS8.3 Mashreq.1 UAT/54 12-May-2009 - Start
    WHEN NO_DATA_FOUND THEN
      begin
        select declarednav
          into pkoutbaseprice
          from fundpricehdrtbl
         where fundid = ipfundid and auth_stat = 'A' and latestprice <> 0;
      exception
        --Retro Done By Rakhi for FCIS 9.0 09-09-2009--Jithin@Mashreq FCIS8.3 Mashreq.1 UAT/54 12-May-2009 - End
        when others then
          operror.errorcode     := 'E-NOPRICE';
          operror.description   := 'Price Not Available';
          operror.errornumber   := 20058;
          operror.procedurename := 'spuhbalancechecks_h_custom';
          operror.tablename     := 'fundpricehdrtbl';
          return;
      end; --Retro Done By Rakhi for FCIS 9.0 09-09-2009--Jithin@Mashreq FCIS8.3 Mashreq.1 UAT/54 12-May-2009
  end;
  --Roji Starts FCIS 6.2 Changes on 12-12-2005.
  --If ipCheckAmtUnits = False Then
  if ipIncCurrTxn = true then
    --fcis 6.3
    --Roji Ends FCIS 6.2 Changes on 12-12-2005.
    if iptransactionmode = 'A' then
      dbg('Entered here...11');
      -- ttempunits     := ipamountapplied / pkoutbaseprice;
      --Tarun Kernel 3-16711218291 Retro 31-Jan-2018 Start
      --tTempUnits 		:= ipAmountApplied / (pkOutBasePrice * (1 + (tFluctuationPercent / 100)));
      tTempUnits 		:= ipAmountApplied / (pkOutBasePrice * (1 - (tFluctuationPercent / 100)));
      --Tarun Kernel 3-16711218291 Retro 31-Jan-2018 End
      pkoutflowvalue 	:= pkoutflowvalue + ipamountapplied;
        --Joseph for HSBC upgrade start
			--Sankha@GSUPP FCIS 6.5 PROD/4352 Changes on 11-Jul-2013 START
            /*
            spcmnround(ttempunits,
                       iproundruleunits,
                       ipdecimalsforunits,
                       NULL,
                       operror.errorcode,
                       operror.description,
                       operror.errornumber,
                       operror.procedurename,
                       ttempunits);
            */
            --Sankha@GSUPP FCIS 6.5 PROD/4352 Changes on 11-Jul-2013 END
	    --Joseph for HSBC upgrade end

      pkoutflowunits := pkoutflowunits + ttempunits;
    elsif iptransactionmode = 'U' then
--FCIS_12.0.4_Forward_Porting_SFR#19784713--STARTS
	
     /* dbg('Entered here...22' || ipunitsapplied);
      ttempamount    := ipunitsapplied * pkoutbaseprice;
      pkoutflowunits := pkoutflowunits + ipunitsapplied; */
	  dbg('Entered here...22' || NVL(ipunitsapplied, 0));
      ttempamount    := NVL(ipunitsapplied, 0) * pkoutbaseprice;
      pkoutflowunits := pkoutflowunits + NVL(ipunitsapplied, 0); 
	
--FCIS_12.0.4_Forward_Porting_SFR#19784713--ENDS
		--Joseph for HSBC upgrade start
            --Sankha@GSUPP FCIS 6.5 PROD/4352 Changes on 11-Jul-2013 START
            /*
            spcmnround(ttempamount,
                       tfundbaseccy.roundofftruncate,
                       tfundbaseccy.noofdecimals,
                       NULL,
                       operror.errorcode,
                       operror.description,
                       operror.errornumber,
                       operror.procedurename,
                       ttempamount);
            */
            --Sankha@GSUPP FCIS 6.5 PROD/4352 Changes on 11-Jul-2013 END
	    --Joseph for HSBC upgrade end

      pkoutflowvalue := pkoutflowvalue + ttempamount;
	--FCIS_12.4.0.0.0$HSBCHK_R13 - Yogesh :: 27/03/2020 :: Starts
	ELSE
		Dbg('Inside Else');
	--FCIS_12.4.0.0.0$HSBCHK_R13 - Yogesh :: 27/03/2020 :: Ends
    end if;
    --Roji Starts FCIS 6.2 Changes on 12-12-2005.
  End If;
  --Roji Ends FCIS 6.2 Changes on 12-12-2005.
  --end Bhaskar Akkubhotlu Added this for AJF/PWT/017 on 20th July 2004.
  dbg('pkoutflowunits ...11' || pkoutflowunits);
  dbg('pkoutflowvalue ...11' || pkoutflowvalue);
	--Joseph for HSBC upgrade start
    --Sankha@GSUPP FCIS 6.5 PROD/4352 Changes on 11-Jul-2013 START
    spcmnround(pkoutflowunits,
               iproundruleunits,
               ipdecimalsforunits,
               NULL,
               operror.errorcode,
               operror.description,
               operror.errornumber,
               operror.procedurename,
               pkoutflowunits);

    spcmnround(pkoutflowvalue,
               tfundbaseccy.roundofftruncate,
               tfundbaseccy.noofdecimals,
               NULL,
               operror.errorcode,
               operror.description,
               operror.errornumber,
               operror.procedurename,
               pkoutflowvalue);

    Dbg('pkoutflowunits after rounding = ' || pkoutflowunits);
    Dbg('pkoutflowvalue after rounding = ' || pkoutflowvalue);
    --Sankha@GSUPP FCIS 6.5 PROD/4352 Changes on 11-Jul-2013 END
    --Joseph for HSBC upgrade end
  dbg('At the Start.... Final Checks...');
  
  --Tarun@HSBC UAT/276 Changes 17-Jan-2018 Start
  Dbg('pkgTransactionBll.pkgTxnAddInfo.TxnMode '||pkgTransactionBll.pkgTxnAddInfo.TxnMode);
  Dbg('pkgtransactionbll.pkgTxn.v_consolidatedtxntbl.allotedflag>> '||pkgtransactionbll.pkgTxn.v_consolidatedtxntbl.allotedflag);
  Dbg('pkgtransactionbll.pkgTxn.v_consolidatedtxntbl.TransactionType>> '||pkgtransactionbll.pkgTxn.v_consolidatedtxntbl.TransactionType);
  If pkgTransactionBll.pkgTxnAddInfo.TxnMode in (2,6) 
    And  NVL(pkgtransactionbll.pkgTxn.v_consolidatedtxntbl.allotedflag,'N') = 'Y'
    And pkgtransactionbll.pkgTxn.v_consolidatedtxntbl.TransactionType ='03' Then
				operror.errorcode     := 'I-SUCCESS';
				operror.description   := 'Activity Completed Successfully';
				operror.errornumber   := 20056;
				operror.procedurename := 'spuhbalancechecks_h_custom';
				return;
  End If;
  --Tarun@HSBC UAT/276 Changes 17-Jan-2018 End
  
  dbg('ipminimumbalancetype...' || ipminimumbalancetype);
  dbg('ipminimumbalance...' || ipminimumbalance);
  IF ipAmountBlockAllowed = 1 THEN
    dbg('Inside tAmountBlockedAllowedFund Condition Check True');
    dbg('Before Calling Of sfCheckUHBlockedAmount function');
    dbg('Param : ipAppDate ' || To_Char(pkAppDate));
    dbg('Param : iptransactiontype ' || To_Char(iptransactiontype));
    dbg('Param : ipUserID ' || To_Char(ipUserID));
    dbg('Param : ipKeyString ' || To_Char(ipKeyString));
    dbg('Param : ipmoduleid ' || To_Char(ipmoduleid));
    dbg('Now Calling sfCheckUHBlockedAmount');
    IF Not sfCheckUHBlockedAmount(ipUnitholderID
                                  --Prakash@FCIS6.5 - HSBC/6.5/ITR2/SCF#1 - 17/02/2007 - Start
                                  --,ipAppDate
                                 ,
                                  pkAppDate
                                  --Prakash@FCIS6.5 - HSBC/6.5/ITR2/SCF#1 - 17/02/2007 - End
                                 ,
                                  ipUserID,
                                  ipKeyString,
                                  operror.errorcode,
                                  operror.description,
                                  operror.errornumber,
                                  operror.procedurename,
                                  ipmoduleid,
                                  tBlockedAmount,
                                  ipFundID) THEN
	  --Keerthi :: R13 SONAR Changes
	  --moved this down
      --Return;
      dbg('sfCheckUHBlockedAmount Returns True');
      -- Applied Amount = pkoutflowunits
      -- Blocked Amount = tBlockedAmount
      -- Existing Banalnce is pkinflowvalue
      dbg('Before Condition Check for pkinflowvalue - tBlockedAmount < pkoutflowvalue');
      dbg('Value pkinflowvalue ' || To_Char(pkinflowvalue));
      dbg('Value tBlockedAmount ' || To_Char(tBlockedAmount));
      dbg('Value pkoutflowvalue ' || To_Char(pkoutflowvalue));
	  --Keerthi :: R13 SONAR Changes
	  RETURN;
    END IF;
    --END IF;
    dbg('Before Condition Check for pkinflowvalue - tBlockedAmount < pkoutflowvalue');
    dbg('Value pkinflowvalue ' || To_Char(pkinflowvalue));
    dbg('Value tBlockedAmount ' || To_Char(tBlockedAmount));
    dbg('Value pkoutflowvalue ' || To_Char(pkoutflowvalue));
    --Prakash@FCIS8.1 - 13/12/2007 - Start
    --pkinflowvalue is filled only for MinBalanceType being 'A'
    If ipminimumbalancetype = 'A' Then
      --Prakash@FCIS8.1 - 13/12/2007 - End
      IF pkinflowvalue - NVL(tBlockedAmount, 0) < pkoutflowvalue THEN
        dbg('Error Due to insufficient balance pkinflowvalue - tBlockedAmount = ' ||
            To_Char(pkinflowvalue - tBlockedAmount) ||
            ' And pkoutflowvalue = ' || To_Char(pkoutflowvalue));
        operror.errorcode     := 'E-INSUFFUNITBAL';
        operror.description   := 'Amount balance insufficient when block amount is considered';
        operror.errornumber   := 23098;
        operror.procedurename := 'spuhbalancechecks_h_custom';
        Return;
      END IF;
      --Prakash@FCIS8.1 - 13/12/2007 - Start
    End If;
    --Prakash@FCIS8.1 - 13/12/2007 - End
  END IF;
  --END Amrit Ranjan
  --Change for HDFC/PWT/V22
  --Soumyakant Starts change on 23-08-2005 for FCIS6.1 - 9NT331 - HDFC/PWT/V 22
  dbg('tnetunallotedamt...' || tnetunallotedamt);
  dbg('pkinflowunits...' || pkinflowunits);
  dbg('pkoutflowunits...' || pkoutflowunits);
  dbg('pkinflowvalue ...' || pkinflowvalue);
  dbg('pkoutflowvalue ...' || pkoutflowvalue);
    DBG('pkgTransactionBll.pkgUnitHolderInfo.UHAccountType=>' || pkgTransactionBll.pkgUnitHolderInfo.UHAccountType);
  --Roji Starts FCIS 6.2 Changes on 12-12-2005
  --If ipCheckAmtUnits = False Then
  If ipCheckAmtUnits = true Then
    --Joseph for HSBC upgrade start
	--Sankha@GSUPP FCIS 6.5 PROD/4394 Changes on 05-Aug-2013 START
        spcmnround(pkinflowunits,
                   iproundruleunits,
                   ipdecimalsforunits,
                   NULL,
                   operror.errorcode,
                   operror.description,
                   operror.errornumber,
                   operror.procedurename,
                   ttempunits);
		--Joseph@HSBCMINT/GLOBALTA-21796 Changes 24-Feb-2023 START
		IF NVL(pkgTransactionBll.pkgUnitHolderInfo.UHAccountType,'#') <> 'FM' THEN
		--Joseph@HSBCMINT/GLOBALTA-21796 Changes 24-Feb-2023 END
			IF tBermudaSpecific = 0 THEN
				IF ttempunits < pkoutflowunits THEN
					IF pkgtxnbll_custom.pkgTxnCustom.v_constxncustom.OUTLOTNUMBER IS NULL THEN	--Sriram@HSBC UAT/660 changes 06-Aug-2019
					operror.errorcode     := 'E-MINUHBALANCE';
					operror.description   := 'Insufficient Unit Balance.';
					--Sriram@HSBC UAT/660 changes 06-Aug-2019 Starts
					ELSE
						operror.errorcode     := 'E-BALANCELOT';
						operror.description   := 'Insufficient Unit Balances for the selected Lot Number';
					END IF;
					--Sriram@HSBC UAT/660 changes 06-Aug-2019 Ends
					operror.errornumber   := 20933;
					operror.procedurename := 'spuhbalancechecks_h_custom';
					RETURN;
				END IF;
			END IF;
		END IF; --Joseph@HSBCMINT/GLOBALTA-21796 Changes 24-Feb-2023
		--Sankha@GSUPP FCIS 6.5 PROD/4394 Changes on 05-Aug-2013 END

		--Malar@HSBC/UAT/4464 7-oct-2013 Start

        --IF ipminimumbalancetype = 'A' THEN
        IF ipminimumbalancetype = 'A' and nvl(ipautoredemptionallowed,0) <> 0 THEN 
        --Malar@HSBC/UAT/4464 7-oct-2013 End
	    --Joseph for HSBC upgrade end
		--start Bhaskar Akkubhotlu added this for AJF/PWT/014 on 20th July 2004.
			--Joseph for HSBC upgrade start
			--javeed on 30-Dec-2009 For Bermuda Phase1 FCIS6.5.HSBCK3.0 - Minimum Holdings Check validation at transaction level Start      
			IF tBERMUDASPECIFIC = 0 THEN
			--javeed on 30-Dec-2009 For Bermuda Phase1 FCIS6.5.HSBCK3.0 - Minimum Holdings Check validation at transaction level END   
			--Joseph for HSBC upgrade end
				--Joseph@HSBCMINT/GLOBALTA-21796 Changes 24-Feb-2023 START
				IF NVL(pkgTransactionBll.pkgUnitHolderInfo.UHAccountType,'#') <> 'FM' THEN
				--Joseph@HSBCMINT/GLOBALTA-21796 Changes 24-Feb-2023 END
				  if (pkinflowvalue - pkoutflowvalue) = 0 then
					operror.errorcode     := 'I-SUCCESS';
					operror.description   := 'Activity Completed Successfully';
					operror.errornumber   := 20056;
					operror.procedurename := 'spuhbalancechecks_h_custom';
					return;
					--end Bhaskar Akkubhotlu added this for AJF/PWT/014 on 20th July 2004.
				  elsif (pkinflowvalue - pkoutflowvalue) < ipminimumbalance then
					operror.errorcode := 'E-BALANCECHK';
					--start Bhaskar Akkubhotlu modified this for AJF/PWT/014 on 22nd July 2004.
					--operror.description := 'Balance will go below the minimum balance as a result of this transaction. Please specify TRANSACTION MODE as PERCENTAGE and TRANSACTION VALUE as 100%.';
					operror.description := 'Balance will go below the minimum balance (of ' ||
										   ipminimumbalance || ' ' || ipfbccy ||
										   ') due to this transaction. The projected amount balance is (' ||
										   (pkinflowvalue - pkoutflowvalue) || ' ' ||
										   ipfbccy ||
										   ').Please specify TXN MODE as PERCENTAGE and TRANSACTION VALUE as 100%';
					--end Bhaskar Akkubhotlu modified this for AJF/PWT/014 on 22nd July 2004.
					operror.errornumber   := 90149;
					operror.procedurename := 'spuhbalancechecks_h_custom';
					return;
					--Jayita start changes for FCIS6.5 ITR1 SCF#130
				  elsif pkoutflowvalue > pkinflowvalue Then
					IF pkgtxnbll_custom.pkgTxnCustom.v_constxncustom.OUTLOTNUMBER IS NULL THEN	--Sriram@HSBC UAT/660 changes 06-Aug-2019
					operror.errorcode     := 'E-MINUHBALANCE';
					operror.description   := 'Insufficient Unit Balance.';
					--Sriram@HSBC UAT/660 changes 06-Aug-2019 Starts
					ELSE
						operror.errorcode     := 'E-BALANCELOT';
						operror.description   := 'Insufficient Unit Balances for the selected Lot Number';
					END IF;
					--Sriram@HSBC UAT/660 changes 06-Aug-2019 Ends
					operror.errornumber   := 20333;
					operror.procedurename := 'spuhbalancechecks_h_custom';
					Return;
					--Jayita end changed for FCIS6.5 ITR1 SCF#130
				  else
					operror.errorcode     := 'I-SUCCESS';
					operror.description   := 'Activity Completed Successfully';
					operror.errornumber   := 20056;
					operror.procedurename := 'spuhbalancechecks_h_custom';
					return;
				  end if;
			  	--Joseph@HSBCMINT/GLOBALTA-21796 Changes 24-Feb-2023 START
				ELSE 
					OPERROR.ERRORCODE     := 'I-SUCCESS';
					OPERROR.DESCRIPTION   := 'Activity Completed Successfully';
					OPERROR.ERRORNUMBER   := 20056;
					OPERROR.PROCEDURENAME := 'spuhbalancechecks_h_custom';
					RETURN;
				END IF;
				--Joseph@HSBCMINT/GLOBALTA-21796 Changes 24-Feb-2023 END
            --Joseph for HSBC upgrade start
	        --javeed on 30-Dec-2009 For Bermuda Phase1 FCIS6.5.HSBCK3.0 - Minimum Holdings Check validation at transaction level Start      
            ELSE
                tuhbal := (pkinflowvalue - pkoutflowvalue);
                IF ipValidationCCY != ipfbccy THEN
                    BEGIN
                        PkgMCcyBatch.spCalcExchAmt(ipfbccy, -- tFromCurrency,
                                                   ipValidationCCY, -- tToCurrency ,
                                                   ipValidationExchgRtSrc,
                                                   tuhbal, --pkgtransactionbll.pkgtxn.transactioncurrencyamount,
                                                   TRUE,
                                                   pkgtransactionbll.pkgtxn.v_consolidatedtxntbl.DealingDate,
                                                   pkgtransactionbll.pkgtxn.v_consolidatedtxntbl.Maker_Dt_stamp,
                                                   'M',
                                                   pkgAllocationStructures.pkgDummyKeystring,
                                                   'SYSTEM',
                                                   tnumExchangeRate,
                                                   tuhbal,
                                                   tnumEuroEquivalent,
                                                   tstrRateType,
                                                   tstrBuySRCSerialNo,
                                                   tstrSellSRCSerialNo,
                                                   tstrDerivedSRCSerialNo,
                                                   opError.ErrorCode,
                                                   opError.ErrorNumber,
                                                   opError.Description,
                                                   opError.ProcedureName);
                    
                        Dbg('The Uh balance after conversion : ' || tuhbal);
                    
                        IF opError.ErrorCode <> 'I-SUCCESS' THEN
                            RETURN;
                        END IF;
                    
                        opError.ErrorCode   := 'I-SUCCESS';
                        opError.Description := 'Exchange Rate Calculations over';
                        opError.ErrorNumber := 20058;
                    
                    EXCEPTION
                        WHEN OTHERS THEN
                            opError.ErrorCode     := 'E-SQLERR';
                            opError.Description   := SubStr(SQLERRM, 1, 255);
                            opError.ErrorNumber   := 20058;
                            opError.ProcedureName := 'spuhbalancechecks_h_custom';
                            RETURN;
                    END;
                END IF;
            
                Dbg('The Uh balance obtained here is2: ' || tuhbal);
                Dbg('The Minimum Balance obtained here is: ' || ipminimumbalance);
            
                --If tuhbal <= ipminimumbalance Then    --Vazeem@HSBC FCIS6.5 UAT/2942 Commented
                Dbg('Entered here to raise the warning as uhBal < MinBal');
                --Raise the warning message...     
                --Vazeem@HSBC FCIS6.5 UAT/2942 Start
                --IF tuhbal = 0 THEN
                --    Dbg('Entered here to raise the warning as uhBal = 0');
                --    opError.ErrorCode     := 'E-TERMINATIONTXN';
                --    opError.Errornumber   := 24670;
                --    opError.Description   := 'This is a Terminating transaction, Unitholder balance will be Zero. Do you want to continue?';
                --    opError.Procedurename := 'sfValidateMinimumBalance';
                --    RETURN; --do not remove
                --Joseph@HSBCMINT/GLOBALTA-21796 Changes 24-Feb-2023 START
				IF NVL(pkgTransactionBll.pkgUnitHolderInfo.UHAccountType,'#') <> 'FM' THEN
				--Joseph@HSBCMINT/GLOBALTA-21796 Changes 24-Feb-2023 END
					IF tuhbal < 0 THEN
						operror.errorcode     := 'E-MINUHBALANCE';
						operror.description   := 'Insufficient Unit Balance.';
						operror.errornumber   := 20333;
						operror.procedurename := 'spuhbalancechecks_h_custom';
						RETURN; --do not remove
						--Else        
					ELSIF tuhbal <= ipminimumbalance THEN
						operror.errorcode := 'E-BALANCECHK';
						operror.description := 'Balance will go below the minimum balance (of ' || ipminimumbalance || ' ' || ipfbccy ||  ') due to this transaction. The projected amount balance is (' || (pkinflowvalue - pkoutflowvalue) || ' ' || ipfbccy || ').Please specify TXN MODE as PERCENTAGE and TRANSACTION VALUE as 100%';
						operror.errornumber   := 90149;
						operror.procedurename := 'spuhbalancechecks_h_custom';
						RETURN; --do not remove
					ELSE
						operror.errorcode     := 'I-SUCCESS';
						operror.description   := 'Activity Completed Successfully';
						operror.errornumber   := 20056;
						operror.procedurename := 'spuhbalancechecks_h_custom';
						RETURN;
					--Vazeem@HSBC FCIS6.5 UAT/2942 End
					END IF;
					--End If; --Vazeem@HSBC FCIS6.5 UAT/2942 Commented
		        --Joseph@HSBCMINT/GLOBALTA-21796 Changes 24-Feb-2023 START					
				ELSE 
					OPERROR.ERRORCODE     := 'I-SUCCESS';
					OPERROR.DESCRIPTION   := 'Activity Completed Successfully';
					OPERROR.ERRORNUMBER   := 20056;
					OPERROR.PROCEDURENAME := 'spuhbalancechecks_h_custom';
					RETURN;
				END IF;
				--Joseph@HSBCMINT/GLOBALTA-21796 Changes 24-Feb-2023 END
                
            END IF;
            --javeed on 30-Dec-2009 For Bermuda Phase1 FCIS6.5.HSBCK3.0 - Minimum Holdings Check validation at transaction level END   
            --Joseph for HSBC upgrade end
        ELSE
			--FOR UNITS
			--Soumyakant Starts change on 23-08-2005 for FCIS6.1 - 9NT331 - HDFC/PWT/V 22
			--FCIS_12.4.0.0.0$HSBCUKTA_R6-Sprint12:: UKTA-6995 :: Bikrant Amrit :: 09-Apr-2019 ::Starts
			DBG('IPTRANSACTIONNUMBER'||IPTRANSACTIONNUMBER);
			DBG('IPFUNDID'||IPFUNDID);
			begin
				SELECT outflowbuffer 
					INTO tOutflowbuffer
				FROM entitybasetbl_custom
				WHERE entityid IN 
				(SELECT amcid 
				FROM funddemographicstbl WHERE fundid = IPFUNDID
				AND RULEEFFECTIVEDATE = (SELECT MAX(RULEEFFECTIVEDATE)
					FROM FUNDDEMOGRAPHICSTBL FDR
					WHERE FDR.FUNDID = IPFUNDID
					AND FDR.RECORD_STAT = 'O'
					AND ONCE_AUTH = 'Y'                 
					AND FDR.FUNDENABLED <> 0
					AND FDR.LATESTRULE <> 0));
			exception
				when no_data_found then
				dbg('no_data_found');
					tOutflowbuffer := NULL; 
				when others then
					dbg('others');
					tOutflowbuffer := NULL; 
			end;
			dbg('test3');
			DBG('tOutflowbuffer'||tOutflowbuffer);
			--FCIS_12.4.0.0.0$HSBCUKTA_R6-Sprint12:: UKTA-6995 :: Bikrant Amrit :: 09-Apr-2019 ::Ends
		  
			--Joseph@HSBCMINT/GLOBALTA-21796 Changes 24-Feb-2023 START
			IF NVL(pkgTransactionBll.pkgUnitHolderInfo.UHAccountType,'#') <> 'FM' THEN
			--Joseph@HSBCMINT/GLOBALTA-21796 Changes 24-Feb-2023 END
			  if pkoutflowunits > pkinflowunits Then
				IF pkgtxnbll_custom.pkgTxnCustom.v_constxncustom.OUTLOTNUMBER IS NULL THEN	--Sriram@HSBC UAT/660 changes 06-Aug-2019
				operror.errorcode     := 'E-MINUHBALANCE';
				operror.description   := 'Insufficient Unit Balance.';
				--Sriram@HSBC UAT/660 changes 06-Aug-2019 Starts
				ELSE
					operror.errorcode     := 'E-BALANCELOT';
					operror.description   := 'Insufficient Unit Balances for the selected Lot Number';
				END IF;
				--Sriram@HSBC UAT/660 changes 06-Aug-2019 Ends
				operror.errornumber   := 20333;
				operror.procedurename := 'spuhbalancechecks_h_custom';
				--Gothandaraman Starts Changes on 14-09-2005 For FCIS6.1-9NT331-HDFC/PWT/V 22
				Return;
				--Gothandaraman Ends Changes on 14-09-2005 For FCIS6.1-9NT331-HDFC/PWT/V 22
				--Soumyakant Ends change on 23-08-2005 for FCIS6.1 - 9NT331 - HDFC/PWT/V 22
				--start Bhaskar Akkubhotlu added this for AJF/PWT/014 on 20th July 2004.
			  else
				if (pkinflowunits - pkoutflowunits) = 0 then
				  opNetUnits:='110';--FCIS_12.4.0.0.0$HSBCUKTA_R6 - Sprint 17:: SHREYA ::UKTA-9383: 13-JUN-2019 
				  operror.errorcode     := 'I-SUCCESS';
				  operror.description   := 'Activity Completed Successfully';
				  operror.errornumber   := 20056;
				  operror.procedurename := 'spuhbalancechecks_h_custom';
				  return;
				  --end Bhaskar Akkubhotlu added this for AJF/PWT/014 on 20th July 2004.
				elsif (pkinflowunits - pkoutflowunits) < ipminimumbalance then
				  operror.errorcode := 'E-BALANCECHK';
				  --start Bhaskar Akkubhotlu modified this for AJF/PWT/014 on 22nd July 2004.
				  --Joseph for HSBC upgrade start
				  --operror.description := 'Balance will go below the minimum balance as a result of this transaction. Please specify TRANSACTION MODE as PERCENTAGE and TRANSACTION VALUE as 100%.';
				  --Joseph for HSBC upgrade end
				  operror.description := 'Balance will go below the minimum balance (of ' ||
										 ipminimumbalance ||
										 ' Units) due to this transaction. The projected unit balance is (' ||
										 (pkinflowunits - pkoutflowunits) ||
										 ').Please specify TXN MODE as PERCENTAGE and TRANSACTION VALUE as 100%';
				  --end Bhaskar Akkubhotlu modified this for AJF/PWT/014 on 22nd July 2004.
				  operror.errornumber   := 90149;
				  operror.procedurename := 'spuhbalancechecks_h_custom';
				  return;
				else
					--FCIS_12.4.0.0.0$HSBCUKTA_R6-Sprint12:: UKTA-6995 :: Bikrant Amrit :: 09-Apr-2019 ::Starts
					dbg('testttt');
					dbg('tOutflowbuffer'||tOutflowbuffer);
					--FCIS_12.4.0.0.0$HSBCUKTA_R6-Sprint13:: UKTA-7594 :: Bikrant Amrit :: 22-Apr-2019 ::Starts
					--IF pkoutflowunits IS NOT NULL THEN
					--FCIS_12.4.0.0.0$HSBCUKTA_R6-Sprint13:: UKTA-7594 :: Bikrant Amrit :: 22-Apr-2019 ::End
					IF tOutflowbuffer IS NOT NULL THEN
						--FCIS_12.4.0.0.0$HSBCUKTA-Sprint14::UKTA_6996 and 7068::Bikrant Amrit:: 09-May-2019 :: Starts
						--IF (pkoutflowunits > (tOutflowbuffer/100)*pkinflowunits) AND (pkoutflowunits < pkinflowunits) THEN 
						IF (pkoutflowunits > (tOutflowbuffer/100)*pkinflowunits) AND (pkoutflowunits < pkinflowunits) AND iptransactionmode = 'A' THEN 
						--FCIS_12.4.0.0.0$HSBCUKTA-Sprint14::UKTA_6996 and 7068::Bikrant Amrit:: 09-May-2019 :: Ends
							dbg('outflow greater than the buffer(%)*inflow');
							--FCIS_12.4.0.0.0$HSBCUKTA-Sprint14::UKTA_6996 and 7068::Bikrant Amrit:: 09-May-2019 :: Starts
							if utpks_utdolt_custom.PkgPrvYrUnits is NULL THEN
							dbg('raising warning');
							--FCIS_12.4.0.0.0$HSBCUKTA-Sprint14::UKTA_6996 and 7068::Bikrant Amrit:: 09-May-2019 :: Ends
							Cspks_Req_Utils.Pr_Log_Error(ipsourceid, 'UTDTXN01', 'W-TXNECD', 'No invest');
							--FCIS_12.4.0.0.0$HSBCUKTA-Sprint14::UKTA_6996 and 7068::Bikrant Amrit:: 09-May-2019 :: Starts
							ELSE
							DBG('ASSIGNING opnetunits');
							opNetUnits := '100';
							END IF;
							--FCIS_12.4.0.0.0$HSBCUKTA-Sprint14::UKTA_6996 and 7068::Bikrant Amrit:: 09-May-2019 :: Ends
							dbg('tOutflowbuffer/100)*pkinflowunits'||(tOutflowbuffer/100)*pkinflowunits);
							dbg('pkoutflowunits'||pkoutflowunits);
						END IF;
					END IF;
					--FCIS_12.4.0.0.0$HSBCUKTA_R6-Sprint12:: UKTA-6995 :: Bikrant Amrit :: 09-Apr-2019 ::Ends
				  operror.errorcode     := 'I-SUCCESS';
				  operror.description   := 'Activity Completed Successfully';
				  operror.errornumber   := 20056;
				  operror.procedurename := 'spuhbalancechecks_h_custom';
				  return;
				end if;
			  end if;
			--Joseph@HSBCMINT/GLOBALTA-21796 Changes 24-Feb-2023 START
			ELSE 
				OPERROR.ERRORCODE     := 'I-SUCCESS';
				OPERROR.DESCRIPTION   := 'Activity Completed Successfully';
				OPERROR.ERRORNUMBER   := 20056;
				OPERROR.PROCEDURENAME := 'spuhbalancechecks_h_custom';
				RETURN;
			END IF;
			--Joseph@HSBCMINT/GLOBALTA-21796 Changes 24-Feb-2023 END			
		END IF;

		--Joseph@HSBCMINT/GLOBALTA-21796 Changes 24-Feb-2023 START
		IF NVL(pkgTransactionBll.pkgUnitHolderInfo.UHAccountType,'#') <> 'FM' THEN
		--Joseph@HSBCMINT/GLOBALTA-21796 Changes 24-Feb-2023 END

			--Pavan,FCIS6.5 HSBC FS#3.25, Start on 08-JAN-2007 - Minimum Holding Check Requirement - Pasted the Code which was commented above
			if tnetunallotedamt <> 0 then
			  IF (pkinflowunits - pkoutflowunits) < 0 Then
				IF pkgtxnbll_custom.pkgTxnCustom.v_constxncustom.OUTLOTNUMBER IS NULL THEN	--Sriram@HSBC UAT/660 changes 06-Aug-2019
				operror.errorcode     := 'E-MINUHBALANCE';
				operror.description   := 'Insufficient Unit Balance.';
				--Sriram@HSBC UAT/660 changes 06-Aug-2019 Starts
				ELSE
					operror.errorcode     := 'E-BALANCELOT';
					operror.description   := 'Insufficient Unit Balances for the selected Lot Number';
				END IF;
				--Sriram@HSBC UAT/660 changes 06-Aug-2019 Ends
				operror.errornumber   := 20333;
				operror.procedurename := 'spuhbalancechecks_h_custom';
				--Gothandaraman Starts Changes on 14-09-2005 For FCIS6.1-9NT331-HDFC/PWT/V 22
				Return;
				--Gothandaraman Ends Changes on 14-09-2005 For FCIS6.1-9NT331-HDFC/PWT/V 22
			  End If;
			elsif pkgclientctrystructures.pkajfspecific = 0 Then
			  operror.errorcode     := 'I-SUCCESS';
			  operror.description   := 'Activity Completed Successfully';
			  operror.errornumber   := 20056;
			  operror.procedurename := 'spuhbalancechecks_h_custom';
			  return;
			--FCIS_12.4.0.0.0$HSBCHK_R13 - Yogesh :: 27/03/2020 :: Starts
			ELSE
				Dbg('Inside Else');
				--FCIS_12.4.0.0.0$HSBCHK_R13 - Yogesh :: 27/03/2020 :: Ends
			end if;
			--Pavan, FCIS6.5 HSBC FS#3.25, End on 08-JAN-2007 --End of the Pasted Code which was Commented above
			--Roji Starts FCIS 6.2 Changes on 12-12-2005
  		--Joseph@HSBCMINT/GLOBALTA-21796 Changes 24-Feb-2023 START			
		ELSE 
			OPERROR.ERRORCODE     := 'I-SUCCESS';
			OPERROR.DESCRIPTION   := 'Activity Completed Successfully';
			OPERROR.ERRORNUMBER   := 20056;
			OPERROR.PROCEDURENAME := 'spuhbalancechecks_h_custom';
			RETURN;
		END IF;
		--Joseph@HSBCMINT/GLOBALTA-21796 Changes 24-Feb-2023 END    
    
  ELSE
    opNetUnits := pkinflowunits - pkoutflowunits;
    opNetBal   := pkinflowvalue - pkoutflowvalue;
    dbg('opNetUnits ____' || opNetUnits);
    dbg('opNetBal ____' || opNetBal);
    operror.errorcode     := 'I-SUCCESS';
    operror.description   := 'Activity Completed Successfully';
    operror.errornumber   := 20056;
    operror.procedurename := 'spuhbalancechecks_h_custom';
  End If;
  --Roji Starts FCIS 6.2 Changes on 12-12-2005
exception
  when others then
    operror.errorcode     := 'I-FAIL';
    operror.description   := substr(sqlerrm, 1, 255);
    operror.errornumber   := 20054;
    operror.procedurename := 'spuhbalancechecks_h_custom';
	--FCIS_12.4.0.0.0$HSBCHK_R18 :: Sanjay Ajit :: Issue 9 :: 28-Oct-2020 :: Starts
	Dbg('In main exception');
	Dbg('DBMS_UTILITY.FORMAT_ERROR_BACKTRACE: '||DBMS_UTILITY.FORMAT_ERROR_BACKTRACE);
	Dbg('DBMS_UTILITY.FORMAT_ERROR_STACK: '||DBMS_UTILITY.FORMAT_ERROR_STACK);
	--FCIS_12.4.0.0.0$HSBCHK_R18 :: Sanjay Ajit :: Issue 9 :: 28-Oct-2020 :: Ends
    return;
end spuhbalancechecks_h_custom;
/
