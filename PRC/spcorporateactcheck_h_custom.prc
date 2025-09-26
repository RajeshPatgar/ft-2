CREATE OR REPLACE PROCEDURE spCorporateActCheck_h_Custom(ipKeyString         CorporateActionsUHSuccessTbl.KeyString%TYPE,
														 ipFundID            FundDemoGraphicsTbl.FundID%TYPE,
														 ipModuleID          ConsolidatedTxnTbl.ModuleID%TYPE,
														 ipFCISDate          SysParamTbl.DateToday%TYPE,
														 ipUserID            ConsolidatedTxnTbl.MAKER_ID%TYPE,
														 ipOnlineCheck       BOOLEAN,
														 ipCalledFromBOD     BOOLEAN,
														 ipAutoInitiation    VARCHAR2,
														 opErrorCode         OUT spResultTbl.ErrorCode%TYPE,
														 ipCalledFromReports BOOLEAN := FALSE)
/*------------------------------------------------------------------------------------------
    ** This source is part of the Oracle FLEXCUBE Investor Servicing Software Product.
    ** Copyright © 1995 - 2015  Oracle AND/or its affiliates.  All rights reserved.
    **                                                 
    ** No part of this work may be reproduced, stored IN a retrieval system,
    ** adopted or transmitted IN any form or by any means, electronic, mechanical, photographic, 
    ** graphic, optic recording or otherwise, translated IN any language or computer language,
    ** without the prior written permission of Oracle AND/or its affiliates.
    ** 
    ** 
    ** Oracle Financial Services Software Limited.
    ** Oracle Park, Off Western Express Highway,
    ** Goregaon (East),
    ** Mumbai - 400 063, India.
    ------------------------------------------------------------------------------------------
    */
	/*
    
    **  CHANGED BY      :   SUMAN KUMAR@FCIS 5.10.1(UT-LEP Integration)
    **  CHANGE DATE     :   19/04/2005
    **  PURPOSE         :   UHDeal At Product AND Product-Fund level
    **
    **  Last Modified By        :Anubhav Kumar
    **  Last modified on        :08/August/2006
    **  Last modified reason    :FCIS 6.4:: impacted by the addition of UH IDS for Policy AND Product combination
    
    
    **  Last Changed By :  B.V.S.Maruthi Rao
    **  Last Change Date : 08-Aug-2006
    **  Reason           : FCIS 6.4 ,HSBC DS#3.1.2.3 SI related changes
    
    **  Last Modified By        : Vipul Patel
    **  Last Modified On        : 21-DEC-2006
    **  Last Modified Reason    : Retro FROM AFS
    
    **  Last Modified By        : Murali
    **  Last Modified On        : 28-12-2007
    **  Last Modified Reason    : FCIS8.1 QT SCF#111
    
    **  Last Modified By    : Susama GVSN
    **  Last modified on    : 15-Oct-2009
    **  Reason        : 9NT1330 - FCIS Kernel9.0 changes
    
    **  Last Modified By    : Suman T/Vijay
    **  Last modified on    : 15-Oct-2009
    **  Reason        : 9NT1330 - FCIS Kernel9.0 changes
    
    ** Last Modified By : Neeraja
    ** Last modified on : 27-Jan-2011
    ** Reason           : FCIS 9.2 Extensbility Changes
    
    ** Last Modified By : Ganesh.A
    ** Last modified on : 23-Aug-2013
    ** Reason           : 9NT1588_FCIS_12.0.1.0.0_SUPPORT_SFR#17353994
    ** Search String    : 9NT1588_FCIS_12.0.1.0.0_SUPPORT_SFR#17353994
    **
    ** Last Modified By : Nitesh Chaturvedi
    ** Last modified on : 15-Oct-2013
    ** Reason           : The ipAutoInitiation flag is passed as 'Y' during EOD batch hence the system would fail to pick the 
                        : funds for corporate merger
    ** Search String    : 9NT1588-FCIS_12.0.1.0.0-SUPPORT-17588407
    
    **  Last Modified By          : Vinoth
    **  Last Modified On          : 30-Jul-2015
    **  Last Modified Reason      : Performance Issues While performing Online Checks AND Jobs are Queued.
    **  Search String             : FCIS_12.1.0_ITR1_SFR#21422626
    
    **  Last Modified By          : Vinoth
    **  Last Modified On          : 11-Sep-2015
    **  Last Modified Reason      : Unalloted Policies or Initial investment Check Addition.
    **  Search String             : FCIS_12.1.0_ITR1_SFR#21546878 
    
    
    **  Last Modified By          : Salonee Madan
    **  Last Modified On          : 20-Apr-2016
    **  Last Modified Reason      : FCIS_12.1.0.0.0$HSBCHK_R1 - HSBC Migration
    **  Search String             : FCIS_12.1.0.0.0$HSBCHK_R1 :: Corporate Actions 
    
    *****************************************************************************/
 AS
	pkgUserLang    smtbs_User.User_Language%TYPE;
	pkgKeyString   CorporateActionsUHSuccessTbl.KeyString%TYPE := ipKeyString;
	pkgFundID      FundDemoGraphicsTbl.FundID%TYPE := ipFundID;
	pkgFCISDate    SysParamTbl.DateToday%TYPE := ipFCISDate;
	pkgOnlineCheck BOOLEAN := ipOnlineCheck;

	pkgFundError       BOOLEAN;
	pkgError           spResultTbl%ROWTYPE;
	tRuleEffectiveDate FundDemoGraphicsTbl.RuleEffectiveDate%TYPE;

	TYPE typeCorpMsg IS TABLE OF CorporateActionsChecksMsgTbl%ROWTYPE INDEX BY BINARY_INTEGER;
	tblCorpMsg   typeCorpMsg;
	pkgDetailLog CorporateActionsDetailLogTbl%ROWTYPE;
	--FCIS_12.4.0.0.0$HSBC_MINT :: Sprint3.3 :: GLOBALTA - 6067 :: Manish Agrawal :: 10-Aug-2021 :: Starts
	pkgCaMaster CORPORATEACTIONSMASTERTBL%ROWTYPE;
	pkgCaDetail CORPORATEACTIONSDETAILTBL%ROWTYPE;
	--FCIS_12.4.0.0.0$HSBC_MINT :: Sprint3.3 :: GLOBALTA - 6067 :: Manish Agrawal :: 10-Aug-2021 :: Ends

	Failure EXCEPTION;

	CURSOR c_CorpMsg IS
		SELECT * FROM CorporateActionsChecksMsgTbl WHERE UserLanguageCode = pkgUserLang;
	--FCIS_12.4.0.0.0$HSBC_MINT :: Sprint3.2 :: GLOBALTA - 1641 :: Manish Agrawal :: 30-Jul-2021 :: Starts
	CURSOR C_CAMASTER IS
    SELECT *
      FROM CORPORATEACTIONSMASTERTBL A
     WHERE (ACTIONSTATUS = 'U' OR ACTIONSTATUS = 'E') 
	 And ActionType = 'M'
	 AND AUTH_STAT = 'A' 
	 AND (FUNDID = DECODE(PKGFUNDID, NULL, FUNDID, PKGFUNDID)
			OR 
			NEWFUNDID = DECODE(PKGFUNDID, NULL, NEWFUNDID, PKGFUNDID)) 
	AND (DECODE(AUTOINITIATION, 0,'N','Y') = NVL(IPAUTOINITIATION,'~')
			OR 
            NVL(IPAUTOINITIATION, '~') = '~')
	
	And Not Exists (Select 1 
					From CORPORATEACTIONSDETAILLOGTBL C
					Where (C.FundID = A.FundID Or C.FundID = A.NewFundID)  
					);

  CURSOR C_CADETAIL(FUND_IN FUNDDEMOGRAPHICSTBL.FUNDID%TYPE) IS
    SELECT *
      FROM CORPORATEACTIONSDETAILTBL
     WHERE NEWFUNDID = FUND_IN 
	 AND (ACTIONSTATUS = 'U' OR ACTIONSTATUS = 'E') 
	 AND AUTH_STAT = 'A';		   	
	--FCIS_12.4.0.0.0$HSBC_MINT :: Sprint3.2 :: GLOBALTA - 1641 :: Manish Agrawal :: 30-Jul-2021 :: Ends
	--Start of FUNCTION
	PROCEDURE Dbg(p_msg VARCHAR2) IS
		l_Msg VARCHAR2(32767);
	BEGIN
		l_Msg := 'spCorporateActCheck_h_Custom ==>' || p_Msg;
		Debug.Pr_Debug('UT', l_Msg);
	END Dbg;
	
	--FCIS_12.4.0.0.0$HSBC_MINT :: Sprint3.2 :: GLOBALTA - 1641 :: Manish Agrawal :: 30-Jul-2021 :: Starts
	FUNCTION SFDETAILLOG RETURN BOOLEAN AS
	BEGIN
		DBG('sfdetaillog-->1');
		DBG('pkgkeystring#'||PKGKEYSTRING ||' '||
		'pkgkeystring#'||PKGDETAILLOG.SERIALNUMBER||' '||
		'  '||PKGFCISDATE||' '||
		' message# '||PKGDETAILLOG.MESSAGE||' '||
		' standardfcismessage# '||PKGDETAILLOG.STANDARDFCISMESSAGE||' '||
		' corporateactionspecific# '||PKGDETAILLOG.CORPORATEACTIONSPECIFIC||' '||
		' severity# '||PKGDETAILLOG.SEVERITY||' '||
		' code# '||PKGDETAILLOG.CODE||' '||
		' fundid# '||PKGFUNDID||' '||
		' subcount# '||PKGDETAILLOG.SUBCOUNT);
		
		INSERT INTO CORPORATEACTIONSDETAILLOGTBL
			(KEYSTRING,
			SERIALNUMBER,
			FCISDATE,
			MESSAGE,
			STANDARDFCISMESSAGE,
			CORPORATEACTIONSPECIFIC,
			CODE,
			SEVERITY,
			FUNDID,
			SUBCOUNT)
		VALUES
			(PKGKEYSTRING,
			PKGDETAILLOG.SERIALNUMBER,
			PKGFCISDATE,
			PKGDETAILLOG.MESSAGE,
			PKGDETAILLOG.STANDARDFCISMESSAGE,
			PKGDETAILLOG.CORPORATEACTIONSPECIFIC,
			PKGDETAILLOG.CODE,
			PKGDETAILLOG.SEVERITY,
			PKGFUNDID,
			PKGDETAILLOG.SUBCOUNT);
		
		IF PKGDETAILLOG.SEVERITY = 'C' THEN
			pkgFundError := TRUE;
		END IF;
		DBG('sfdetaillog-->'||SQL%ROWCOUNT);
		COMMIT;
		RETURN TRUE;
	EXCEPTION
	--FCIS_14.4.0.0.0$HSBCHK_R18.x : SONAR CHANGES : SPRINT 3.3 ::  M S Pooja Yadav :: 13-Aug-2021 :: Starts
	WHEN NO_DATA_FOUND THEN 
		dbg('NO DATA');
	--FCIS_14.4.0.0.0$HSBCHK_R18.x : SONAR CHANGES : SPRINT 3.3 ::  M S Pooja Yadav :: 13-Aug-2021 :: Ends
	WHEN OTHERS THEN
		PKGERROR.ERRORCODE   := 'E-INSCORPDTLLOG';
		PKGERROR.TABLENAME   := 'corporateactionsdetaillogtbl';
		PKGERROR.DESCRIPTION := SUBSTR('Error in insert in corporateactionsdetaillogtbl ' ||
									PKGDETAILLOG.SERIALNUMBER || ' ' ||
									SQLERRM,
									1,
									255);
		PKGERROR.ERRORNUMBER := 20635;
		TBLCORPMSG.DELETE;
		RETURN FALSE;
	END SFDETAILLOG;

	FUNCTION SFNEWCHECKFORFUNDMERGER_CUSTOM(P_NEWFUNDID FUNDDEMOGRAPHICSTBL.FUNDID%TYPE,
									P_OLDFUNDID FUNDDEMOGRAPHICSTBL.FUNDID%TYPE,
									P_ACTIONDATE CORPORATEACTIONSMASTERTBL.ACTIONDATE%TYPE,
									P_SERIALNO CORPORATEACTIONSMASTERTBL.SERIALNO%TYPE)
	RETURN BOOLEAN AS
	
	CURSOR C_FUNDISA IS
	SELECT DISTINCT A.FUNDID
	--FCIS_12.4.0.0.0$HSBC_MINT :: Sprint3.3 :: GLOBALTA - 6067 :: Manish Agrawal :: 10-Aug-2021 :: Starts
	--FROM FUNDINVESTMENTACCOUNTTBL A, FUNDDEMOGRAPHICSHISTTBL B
	FROM FUNDINVESTMENTACCOUNTTBL A, FUNDDEMOGRAPHICSTBL B
	--FCIS_12.4.0.0.0$HSBC_MINT :: Sprint3.3 :: GLOBALTA - 6067 :: Manish Agrawal :: 10-Aug-2021 :: Ends
	WHERE A.FUNDID = P_OLDFUNDID
	AND A.FUNDID = B.FUNDID
	AND A.RULEEFFECTIVEDATE = B.RULEEFFECTIVEDATE
	AND LATESTRULE <> 0	
	AND B.AUTH_STAT = 'A'
	AND A.ACCOUNTTYPE IN ('IS', 'AP')
	AND NOT EXISTS
		(SELECT 1
		--FCIS_12.4.0.0.0$HSBC_MINT :: Sprint3.3 :: GLOBALTA - 6067 :: Manish Agrawal :: 10-Aug-2021 :: Starts
		--FROM FUNDINVESTMENTACCOUNTTBL FIT, FUNDDEMOGRAPHICSHISTTBL FDT
		FROM FUNDINVESTMENTACCOUNTTBL FIT, FUNDDEMOGRAPHICSTBL FDT
		--FCIS_12.4.0.0.0$HSBC_MINT :: Sprint3.3 :: GLOBALTA - 6067 :: Manish Agrawal :: 10-Aug-2021 :: Ends
		WHERE FIT.FUNDID = P_NEWFUNDID
		AND FIT.FUNDID = FDT.FUNDID
		AND FIT.RULEEFFECTIVEDATE = FDT.RULEEFFECTIVEDATE
		AND LATESTRULE <> 0
		AND FDT.AUTH_STAT = 'A'
		AND ACCOUNTTYPE IN ('IS', 'AP'))
	AND EXISTS
		(SELECT 1
		--FCIS_12.4.0.0.0$HSBC_MINT :: Sprint3.3 :: GLOBALTA - 6067 :: Manish Agrawal :: 10-Aug-2021 :: Starts
		--FROM FUNDINVESTMENTACCOUNTTBL FI, FUNDDEMOGRAPHICSHISTTBL FD
		FROM FUNDINVESTMENTACCOUNTTBL FI, FUNDDEMOGRAPHICSTBL FD
		--FCIS_12.4.0.0.0$HSBC_MINT :: Sprint3.3 :: GLOBALTA - 6067 :: Manish Agrawal :: 10-Aug-2021 :: Ends
		WHERE FI.FUNDID = P_NEWFUNDID
		AND FI.FUNDID = FD.FUNDID
		AND FI.RULEEFFECTIVEDATE = FD.RULEEFFECTIVEDATE
		AND LATESTRULE <> 0
		AND FD.AUTH_STAT = 'A');
	
	CURSOR C_FUNDENTITY IS
	--FCIS_12.4.0.0.0$HSBC_MINT :: Sprint3.3 :: GLOBALTA - 6067 :: Manish Agrawal :: 10-Aug-2021 :: Starts
	/*SELECT DISTINCT A.FUNDID,A.ENTITYTYPE,A.ENTITYID
	FROM FUNDENTITYTBL A, FUNDDEMOGRAPHICSHISTTBL B
	WHERE A.FUNDID = P_OLDFUNDID
	AND A.FUNDID = B.FUNDID
	AND LATESTRULE <> 0
	AND B.AUTH_STAT = 'A'
	AND A.ENTITYTYPE='U'
	AND A.AUTH_STAT = 'A'	
	AND NOT EXISTS
		(SELECT 1
		FROM FUNDENTITYTBL FE, FUNDDEMOGRAPHICSHISTTBL FDT
		WHERE FE.FUNDID = P_NEWFUNDID
		AND FE.FUNDID = FDT.FUNDID
		AND LATESTRULE <> 0
		AND FDT.AUTH_STAT = 'A'
		AND FE.AUTH_STAT = 'A'
		AND FE.ENTITYTYPE=A.ENTITYTYPE
		AND FE.ENTITYID=A.ENTITYID);*/
	SELECT 	A.UNITHOLDERID,
		A.FUNDID
		FROM AGEINGHIERARCHYTBL A, UNITHOLDERSERIALTBL B, UNITHOLDERTBL C,AGEINGTBL D, CONSOLIDATEDTXNTBL H
		WHERE A.FUNDID = P_OLDFUNDID
		AND A.ENTRYDATE <= P_ACTIONDATE
		AND A.UNITHOLDERID = B.UNITHOLDERID
		AND A.POLICYNUMBER = B.POLICYNUMBER
		AND C.UNITHOLDERID = B.UNITHOLDERID
		AND D.TRANSACTIONNUMBER = A.TRANSACTIONNUMBER
		AND D.LINKTRANSACTIONNUMBER = A.LINKTXNNUMBER
		AND D.LINKTRANSACTIONDATE = A.LINKTXNDATE
		AND A.TXNSOURCE = D.TXNSOURCE
		AND D.TXNCATEGORY = B.TXNCATEGORY
		AND A.FUNDID = D.FUNDID
		AND A.UNITHOLDERID = D.UNITHOLDERID
		AND C.ONCE_AUTH = 'Y' AND C.RECORD_STAT ='O'
		AND H.TRANSACTIONNUMBER = D.TRANSACTIONNUMBER
		AND NOT EXISTS (SELECT 1
						FROM CORPORATEACTIONSUHSUCCESSTBL B
						WHERE B.UNITHOLDERID = A.UNITHOLDERID
						AND SERIALNO = P_SERIALNO
						AND B.FUNDID = P_OLDFUNDID
						AND B.POLICYNUMBER = A.POLICYNUMBER
						AND B.PRODUCTID = A.PRODUCTID)
		AND EXISTS(SELECT 1 FROM FUNDENTITYTBL 
					WHERE FUNDID=P_NEWFUNDID 
					AND ENTITYTYPE='U' 
					--Khalandar H@HSBC ITR2/27 Changes 01-Sep-2021 Start
					AND RECORD_STAT = 'O'
					--Khalandar H@HSBC ITR2/27 Changes 01-Sep-2021 End
					AND AUTH_STAT='A'
					--Sathiss::GDTA-14738::06-May-2025::Start
					--this check is required only RestrictiveList is zero
					--as non RestrictiveList will also be maintained
					AND RestrictiveList = 0
					--Sathiss::GDTA-14738::06-May-2025::End
					)
		AND NOT EXISTS(SELECT 1 FROM FUNDENTITYTBL 
						WHERE FUNDID=P_NEWFUNDID 
						AND ENTITYTYPE='U' 
						--Khalandar H@HSBC ITR2/27 Changes 01-Sep-2021 Start
						AND RECORD_STAT = 'O'
						--Khalandar H@HSBC ITR2/27 Changes 01-Sep-2021 End
						AND ENTITYID=D.UNITHOLDERID 
						AND AUTH_STAT='A')
    		GROUP BY A.UNITHOLDERID,
					A.FUNDID
		HAVING SUM(A.UNITSALLOTED) > 0;	
	--FCIS_12.4.0.0.0$HSBC_MINT :: Sprint3.3 :: GLOBALTA - 6067 :: Manish Agrawal :: 10-Aug-2021 :: Ends
	CURSOR C_UHFUNDBALANCE IS
	SELECT 	A.UNITHOLDERID,
		A.FUNDID,
		A.PRODUCTID,
		A.POLICYNUMBER,
		B.UHSERIALNUMBER,
		C.CIFNUMBER,
		D.TXNCATEGORY,
		SUM(A.UNITSALLOTED) AS UNITBALANCE,
		A.AGENTCODE,
		A.BRANCHCODE,
		A.ACCOUNTOFFICER,
		A.IFA,
		D.UNITSCLASSIFICATION,
		H.TRANSACTIONCURRENCY
		FROM AGEINGHIERARCHYTBL A, UNITHOLDERSERIALTBL B, UNITHOLDERTBL C,AGEINGTBL D, CONSOLIDATEDTXNTBL H
		WHERE A.FUNDID = P_OLDFUNDID
		AND A.ENTRYDATE <= P_ACTIONDATE
		AND A.UNITHOLDERID = B.UNITHOLDERID
		AND A.POLICYNUMBER = B.POLICYNUMBER
		AND C.UNITHOLDERID = B.UNITHOLDERID
		AND D.TRANSACTIONNUMBER = A.TRANSACTIONNUMBER
		AND D.LINKTRANSACTIONNUMBER = A.LINKTXNNUMBER
		AND D.LINKTRANSACTIONDATE = A.LINKTXNDATE
		AND A.TXNSOURCE = D.TXNSOURCE
		AND D.TXNCATEGORY = B.TXNCATEGORY
		AND A.FUNDID = D.FUNDID
		AND A.UNITHOLDERID = D.UNITHOLDERID
		AND C.ONCE_AUTH = 'Y' AND C.RECORD_STAT ='O'
		AND H.TRANSACTIONNUMBER = D.TRANSACTIONNUMBER
		AND NOT EXISTS (SELECT 1
						FROM CORPORATEACTIONSUHSUCCESSTBL B
						WHERE B.UNITHOLDERID = A.UNITHOLDERID
						AND SERIALNO = P_SERIALNO
						AND B.FUNDID = P_OLDFUNDID
						AND B.POLICYNUMBER = A.POLICYNUMBER
						AND B.PRODUCTID = A.PRODUCTID)
		GROUP BY A.UNITHOLDERID,
					A.FUNDID,
					A.PRODUCTID,
					A.POLICYNUMBER,
					B.UHSERIALNUMBER,
					C.CIFNUMBER,
					D.TXNCATEGORY,
					A.AGENTCODE,
					A.BRANCHCODE,
					A.ACCOUNTOFFICER,
					A.IFA,
					D.UNITSCLASSIFICATION,
					H.TRANSACTIONCURRENCY
		HAVING SUM(A.UNITSALLOTED) > 0;
	--FCIS_12.4.0.0.0$HSBC_MINT :: Sprint3.3 :: GLOBALTA - 5754 :: Manish Agrawal :: 06-Aug-2021 :: Starts	
	CURSOR C_FUNDRSPALLOWED IS
	SELECT DISTINCT A.FUNDID,SI.UNITHOLDERID
	FROM TXNPROCESSINGRULESTBL A, 
		 FUNDDEMOGRAPHICSTBL B,
		 SIMASTERTBL SI,
		 SIFUNDTBL SIF
	WHERE A.FUNDID = P_OLDFUNDID
	AND A.FUNDID = B.FUNDID
	AND A.RULEEFFECTIVEDATE = B.RULEEFFECTIVEDATE
	AND B.LATESTRULE <> 0	
	AND B.AUTH_STAT = 'A'
	AND A.ALLOWSYSTEMATICPLANS <>0
	AND SI.SIID=SIF.SIID
	AND SI.SISTATUS='A'
	AND SI.LATESTRULE<>0          
	AND SI.TRANSACTIONTYPE=A.TRANSACTIONTYPE
	AND SI.RULEEFFECTIVEDATE = SIF.RULEEFFECTIVEDATE  
	AND (SIF.FUNDID=A.FUNDID)
	AND  EXISTS
		(SELECT 1
		FROM TXNPROCESSINGRULESTBL TPR, FUNDDEMOGRAPHICSTBL FD
		WHERE TPR.FUNDID = P_NEWFUNDID
		AND TPR.FUNDID = FD.FUNDID
		AND TPR.RULEEFFECTIVEDATE = FD.RULEEFFECTIVEDATE
		AND LATESTRULE <> 0
		AND FD.AUTH_STAT = 'A'
		AND TPR.TRANSACTIONTYPE=A.TRANSACTIONTYPE
		AND TPR.ALLOWSYSTEMATICPLANS =0);
		
	CURSOR C_UHIDS
	IS
	SELECT * FROM INCOMEDISTRIBUTIONSETUPTBL A
	WHERE FUNDID=P_NEWFUNDID
	AND LATESTRULE<>0 
	AND EXISTS
		(SELECT 1 FROM INCOMEDISTRIBUTIONSETUPTBL B
			WHERE FUNDID=P_OLDFUNDID
			AND IDSENTITYID=A.IDSENTITYID
			AND IDSENTITYTYPE=A.IDSENTITYTYPE
			AND (NVL(A.XFERACCOUNTNUMBER,'~')<>NVL(XFERACCOUNTNUMBER,'~')			
			OR A.SUBPAYMENTMODE<>B.SUBPAYMENTMODE)
			AND LATESTRULE<>0);
	
	--FCIS_12.4.0.0.0$HSBC_MINT :: Sprint3.3 :: GLOBALTA - 5754 :: Manish Agrawal :: 05-Aug-2021 :: Ends
	
	tThresholdUnits		CONSOLIDATEDTXNTBL.UNITSAPPLIED%Type;
	--FCIS_14.4.0.0.0$HSBCHK_R18.x : SONAR CHANGES : SPRINT 3.3 ::  M S Pooja Yadav :: 13-Aug-2021 :: Starts
	--I	PLS_INTEGER;
	--FCIS_14.4.0.0.0$HSBCHK_R18.x : SONAR CHANGES : SPRINT 3.3 ::  M S Pooja Yadav :: 13-Aug-2021 :: Ends
BEGIN
	DBG('SFNEWCHECKFORFUNDMERGER_CUSTOM Starts');
	BEGIN
		SELECT	TO_NUMBER(ParamValue)
		INTO	tThresholdUnits	
		FROM PARAMSTBL
		WHERE PARAMCODE='MERGERTHRESHHOLD'
		AND PARAMLANGUAGE=PKGGLOBAL.LANGUAGE;	
	DBG('SFNEWCHECKFORFUNDMERGER tThresholdUnits '||tThresholdUnits);	
		
	EXCEPTION
	WHEN NO_DATA_FOUND THEN	
		PKGERROR.ERRORCODE := 'E-NODATA';
		PKGERROR.TABLENAME := NULL;
		PKGERROR.DESCRIPTION := SUBSTR(SQLERRM, 1, 255) || '- sfNewCheckForFundMerger';
		PKGERROR.ERRORNUMBER := 20054;
		TBLCORPMSG.DELETE;
		RETURN FALSE;
	WHEN OTHERS THEN
		PKGERROR.ERRORCODE := 'E-SQLERR';
		PKGERROR.TABLENAME := NULL;
		PKGERROR.DESCRIPTION := SUBSTR(SQLERRM, 1, 255) || '- sfNewCheckForFundMerger';
		PKGERROR.ERRORNUMBER := 20054;
		TBLCORPMSG.DELETE;
		RETURN FALSE;
	END;
		
	DBG('C_FUNDISA Starts');
	FOR EACHREC IN C_FUNDISA LOOP
		DBG('C_FUNDISA P_NEWFUNDID '||P_NEWFUNDID);
		PKGDETAILLOG := NULL;
		PKGDETAILLOG.SERIALNUMBER := TBLCORPMSG(26).SERIALNUMBER;
		PKGDETAILLOG.MESSAGE      := TBLCORPMSG(26).MESSAGE;
		PKGDETAILLOG.STANDARDFCISMESSAGE     := 0;
		PKGDETAILLOG.CORPORATEACTIONSPECIFIC := 1;
		PKGDETAILLOG.CODE := 'The new fund id ' || P_NEWFUNDID ||' does not allow ISA investors' ;
		PKGDETAILLOG.SEVERITY := TBLCORPMSG(26).SEVERITY;
	
		IF NOT SFDETAILLOG THEN
		RETURN FALSE;
		END IF;
	END LOOP;
	
	FOR EACHREC IN C_FUNDENTITY LOOP
		DBG('C_FUNDENTITY P_NEWFUNDID '||P_NEWFUNDID);
		DBG('C_FUNDENTITY UNITHOLDERID '||EACHREC.UNITHOLDERID);
		PKGDETAILLOG := NULL;
		PKGDETAILLOG.SERIALNUMBER := TBLCORPMSG(27).SERIALNUMBER;
		PKGDETAILLOG.MESSAGE      := TBLCORPMSG(27).MESSAGE;
		PKGDETAILLOG.STANDARDFCISMESSAGE     := 0;
		PKGDETAILLOG.CORPORATEACTIONSPECIFIC := 1;
		--FCIS_12.4.0.0.0$HSBC_MINT :: Sprint3.3 :: GLOBALTA - 6067 :: Manish Agrawal :: 10-Aug-2021 :: Starts
		--PKGDETAILLOG.CODE := 'The Entity ' || EACHREC.ENTITYID ||' is not mapped to the new fund id '||P_NEWFUNDID;
		PKGDETAILLOG.CODE := EACHREC.UNITHOLDERID;
		--FCIS_12.4.0.0.0$HSBC_MINT :: Sprint3.3 :: GLOBALTA - 6067 :: Manish Agrawal :: 10-Aug-2021 :: Ends
		PKGDETAILLOG.SEVERITY := TBLCORPMSG(27).SEVERITY;
	
		IF NOT SFDETAILLOG THEN
			RETURN FALSE;
		END IF;
	END LOOP;
	
	FOR EACHREC IN C_UHFUNDBALANCE LOOP
		DBG('C_UHFUNDBALANCE P_NEWFUNDID '||P_NEWFUNDID);
		--FCIS_12.4.0.0.0$HSBC_MINT :: Sprint3.3 :: GLOBALTA - 6067 :: Manish Agrawal :: 10-Aug-2021 :: Starts
		--IF EACHREC.UNITBALANCE < tThresholdUnits THEN
		IF (pkgCaDetail.MERGERPARENTRATIO IS NULL) OR (pkgCaDetail.MERGERRESULTANTRATIO IS NULL) THEN
			BEGIN
				SELECT DECLAREDNAV
				INTO pkgCaDetail.MERGERRESULTANTRATIO
				FROM FUNDPRICEHDRTBL
				WHERE FUNDID = pkgCaDetail.OLDFUNDID
				AND EFFECTIVEDATE = pkgCaDetail.ACTIONDATE;
				DBG('pkgCaDetail.MERGERRESULTANTRATIO '||pkgCaDetail.MERGERRESULTANTRATIO);
				
				SELECT DECLAREDNAV
				INTO pkgCaDetail.MERGERPARENTRATIO
				FROM FUNDPRICEHDRTBL
				WHERE FUNDID = pkgCaDetail.NEWFUNDID
				AND EFFECTIVEDATE = pkgCaDetail.ACTIONDATE;
				DBG('pkgCaDetail.MERGERPARENTRATIO '||pkgCaDetail.MERGERPARENTRATIO);
			EXCEPTION
				WHEN NO_DATA_FOUND THEN
					PKGERROR.ERRORCODE   := 'E-NOTFOUND';
					PKGERROR.TABLENAME   := NULL;
					PKGERROR.DESCRIPTION := 'Price not available for action date';
					PKGERROR.ERRORNUMBER := 20651;
					RAISE Failure;
				WHEN OTHERS THEN
					PKGERROR.ERRORCODE   := 'E-SQLERR';
					PKGERROR.TABLENAME   := NULL;
					PKGERROR.DESCRIPTION := SUBSTR(SQLERRM, 1, 255);
					PKGERROR.ERRORNUMBER := 20652;
					RAISE Failure;
			END;
		END IF;
		IF pkgCaDetail.MERGERRESULTANTRATIO < pkgCaDetail.MERGERPARENTRATIO  AND EACHREC.UNITBALANCE < tThresholdUnits THEN 
		--FCIS_12.4.0.0.0$HSBC_MINT :: Sprint3.3 :: GLOBALTA - 6067 :: Manish Agrawal :: 10-Aug-2021 :: Ends
			PKGDETAILLOG := NULL;
			PKGDETAILLOG.SERIALNUMBER := TBLCORPMSG(28).SERIALNUMBER;
			PKGDETAILLOG.MESSAGE      := TBLCORPMSG(28).MESSAGE;
			PKGDETAILLOG.STANDARDFCISMESSAGE     := 0;
			PKGDETAILLOG.CORPORATEACTIONSPECIFIC := 1;
			PKGDETAILLOG.CODE := 'The Unit balance for UH ' || EACHREC.UNITHOLDERID ||' in Fund '||P_OLDFUNDID||' is very low for merger';
			PKGDETAILLOG.SEVERITY := TBLCORPMSG(28).SEVERITY;
		
			IF NOT SFDETAILLOG THEN
				RETURN FALSE;
			END IF;
		END IF;
	END LOOP;	
	--FCIS_12.4.0.0.0$HSBC_MINT :: Sprint3.3 :: GLOBALTA - 5754 :: Manish Agrawal :: 06-Aug-2021 :: Starts
	FOR EACHREC IN C_FUNDRSPALLOWED LOOP
		DBG('C_FUNDSIALLOWED P_NEWFUNDID '||P_NEWFUNDID);
	
		PKGDETAILLOG := NULL;
		PKGDETAILLOG.SERIALNUMBER				:= TBLCORPMSG(29).SERIALNUMBER;
		PKGDETAILLOG.MESSAGE					:= TBLCORPMSG(29).MESSAGE;
		PKGDETAILLOG.STANDARDFCISMESSAGE		:= 0;
		PKGDETAILLOG.CORPORATEACTIONSPECIFIC	:= 1;
		PKGDETAILLOG.CODE						:= EACHREC.UNITHOLDERID;
		PKGDETAILLOG.SEVERITY					:= TBLCORPMSG(29).SEVERITY;
	
		IF NOT SFDETAILLOG THEN
			RETURN FALSE;
		END IF;	
	END LOOP;	
	FOR EACHREC IN C_UHIDS LOOP
		DBG('C_UHIDS P_NEWFUNDID '||P_NEWFUNDID);
	
		PKGDETAILLOG := NULL;
		PKGDETAILLOG.SERIALNUMBER				:= TBLCORPMSG(30).SERIALNUMBER;
		PKGDETAILLOG.MESSAGE					:= TBLCORPMSG(30).MESSAGE;
		PKGDETAILLOG.STANDARDFCISMESSAGE		:= 0;
		PKGDETAILLOG.CORPORATEACTIONSPECIFIC	:= 1;
		PKGDETAILLOG.CODE						:= EACHREC.IDSENTITYID;
		PKGDETAILLOG.SEVERITY					:= TBLCORPMSG(30).SEVERITY;
			
		IF NOT SFDETAILLOG THEN
			RETURN FALSE;
		END IF;	
	END LOOP;	
	--FCIS_12.4.0.0.0$HSBC_MINT :: Sprint3.3 :: GLOBALTA - 5754 :: Manish Agrawal :: 06-Aug-2021 :: Ends
	RETURN TRUE;
	
	EXCEPTION
	--FCIS_14.4.0.0.0$HSBCHK_R18.x : SONAR CHANGES : SPRINT 3.3 ::  M S Pooja Yadav :: 13-Aug-2021 :: Starts
	WHEN NO_DATA_FOUND THEN 
		dbg('NO DATA');
	--FCIS_14.4.0.0.0$HSBCHK_R18.x : SONAR CHANGES : SPRINT 3.3 ::  M S Pooja Yadav :: 13-Aug-2021 :: End
	WHEN OTHERS THEN
		PKGERROR.ERRORCODE := 'E-SQLERR';
		PKGERROR.TABLENAME := NULL;
		PKGERROR.DESCRIPTION := SUBSTR(SQLERRM, 1, 255) || '- sfNewCheckForFundMerger';
		PKGERROR.ERRORNUMBER := 20054;
		TBLCORPMSG.DELETE;
		RETURN FALSE;
	END SFNEWCHECKFORFUNDMERGER_CUSTOM;
	--FCIS_12.4.0.0.0$HSBC_MINT :: Sprint3.2 :: GLOBALTA - 1641 :: Manish Agrawal :: 30-Jul-2021 :: Ends

	--FCIS_12.1.0.0.0$HSBCHK_R1 :: Corporate Actions :: Salonee :: 20-Apr-2016 :: Start
	FUNCTION sfSpecificChecks RETURN BOOLEAN AS
	
		--Thulasiram.s@HSBC FCIS6.5 PROD/1780 - 12/12/2008 - Start
		CURSOR c_RedDateRange IS
			SELECT a.FundID
			  FROM TxnProcessingRulesTbl a, CorporateActionsMasterTbl b
			 WHERE a.FundID = NVL(pkgFundID, a.FundID)
			   AND a.FundID = b.NewFundID
			   AND b.ActionType = 'L'
			   AND b.Auth_Stat = 'A'
			   AND b.OldSerialNo IS NULL
			   AND b.ProcessedDate IS NULL
			   AND a.TransactionType = '03'
			   AND (b.ActionDate < a.TransactionStartDate OR b.ActionDate > a.TransactionEndDate)
			   AND a.RuleEffectiveDate = tRuleEffectiveDate;
		--Thulasiram.s@HSBC FCIS6.5 PROD/1780 - 12/12/2008 - End
		--FCIS_14.4.0.0.0$HSBC_MINT :: Sprint_20 :: GLOBALTA - 3443 :: Bikrant Amrit :: 31-Mar-2021 :: Starts
		/*
		--FCIS_14.4.0.0.0$HSBC_MINT :: Sprint_20 :: GLOBALTA - 554 :: Bikrant Amrit :: 19-Mar-2021 :: Starts		
		CURSOR C_CONFRED IS
			SELECT TRANSACTIONNUMBER
			FROM CONSOLIDATEDTXNTBL    A,
				TXNPROCESSINGRULESTBL B,
				FUNDDEMOGRAPHICSTBL   C
			WHERE  B.FUNDID = A.FUNDID AND
				A.TRANSACTIONTYPE = '03' AND ALLOTEDFLAG = 'Y' AND
				UNITSCONFIRMED > 0 AND B.TRANSACTIONTYPE = A.TRANSACTIONTYPE AND
				B.FUNDID = C.FUNDID AND
				B.RULEEFFECTIVEDATE = C.RULEEFFECTIVEDATE AND
				C.LATESTRULE <> 0 AND EXISTS
			(SELECT 1
					FROM ALLOCATIONTBL B
					WHERE TRANSACTIONNUMBER = A.TRANSACTIONNUMBER AND
						CONFIRMATIONDATE IS NULL) AND
				(DATEALLOTED + CONFIRMATIONLAG) <= PKGFCISDATE AND
				TRANSACTIONNUMBER <> NVL(OLDTRANSACTIONNUMBER, '~')
			AND EXISTS (SELECT 1 FROM CORPORATEACTIONSDETAILLOGTBL WHERE SERIALNUMBER = '10' AND KEYSTRING = pkgKeyString AND CODE = A.TRANSACTIONNUMBER )
			AND 0 != pkgcorporateactions_h_custom.fngeteligibleamc(a.fundid);
	 --FCIS_14.4.0.0.0$HSBC_MINT :: Sprint_20 :: GLOBALTA - 554 :: Bikrant Amrit :: 19-Mar-2021 :: Ends
	 */
	 --FCIS_14.4.0.0.0$HSBC_MINT :: Sprint_20 :: GLOBALTA - 3443 :: Bikrant Amrit :: 31-Mar-2021 :: Ends
	BEGIN
	
		Dbg('pkgFundID : ' || pkgFundID);
		Dbg('pkgFCISDate : ' || pkgFCISDate);
	
		SELECT MAX(RuleEffectiveDate)
		  INTO tRuleEffectiveDate
		  FROM FundDemoGraphicsTbl
		 WHERE FundID = pkgFundID
		   AND RuleEffectiveDate <= pkgFCISDate
		   --Kiran Karar : J2EEUK Change : 6-July-2020 : Starts
		   --AND Auth_Stat = 'A';
             AND ONCE_AUTH ='Y' AND RECORD_STAT ='O';
           --Kiran Karar : J2EEUK Change : 6-July-2020 : Ends			 
		Dbg('tRuleEffectiveDate : ' || tRuleEffectiveDate);
	
		IF pkgOnlineCheck THEN
			--Check 24. This corresponds to SerialNumber 165 IN PreEODTempTbl_FMG
			--Liquidation Date should be within the Range of Redemption Start and End Dates In Fund Rules TPR
			--Pranath@UAT/731 Changes 03-OCT-19 Starts --Updated Serial No to 25 as Kernel msgs are Overriden			
			Dbg('Inside Online Check');
			--Thulasiram.s@HSBC FCIS6.5 PROD/1780 - 12/12/2008 - Start
			FOR EachFund IN c_RedDateRange
			LOOP
				pkgDetailLog := NULL;
			
				Dbg('EachFund.FundID : ' || EachFund.FundID);
				Dbg('tblCorpMsg(24).SerialNumber : ' || tblCorpMsg(25).SerialNumber);
				Dbg('tblCorpMsg(24).Message : ' || tblCorpMsg(25).Message);
			
				pkgDetailLog.SerialNumber            := tblCorpMsg(25).SerialNumber;
				pkgDetailLog.Message                 := tblCorpMsg(25).Message;
				pkgDetailLog.StandardFCISMessage     := 0;
				pkgDetailLog.CorporateActionSpecific := 1;
				pkgDetailLog.Code                    := EachFund.FundID;
				pkgDetailLog.Severity                := tblCorpMsg(25).Severity;
			
				--FCIS_12.1.0.0.0$HSBCHK_R1 :: Corporate Actions :: Salonee :: 20-Apr-2016 :: Start
				INSERT INTO CorporateActionsDetailLogTbl
					(KeyString, SerialNumber, FCISDate, Message, StandardFCISMessage, CorporateActionSpecific, Code, Severity, FundID, SubCount)
				VALUES
					(pkgKeyString,
					 tblCorpMsg(25).SerialNumber,
					 pkgFCISDate,
					 tblCorpMsg(25).Message,
					 0,
					 1,
					 EachFund.FundID,
					 tblCorpMsg(25).Severity,
					 pkgFundID,
					 NULL);
			
				IF tblCorpMsg(25).Severity = 'C' THEN
					pkgFundError := TRUE;
				END IF;
			
				COMMIT;
				--FCIS_12.1.0.0.0$HSBCHK_R1 :: Corporate Actions :: Salonee :: 20-Apr-2016 :: End
			END LOOP;
			--Thulasiram.s@HSBC FCIS6.5 PROD/1780 - 12/12/2008 - End
			--Pranath@UAT/731 Changes 03-OCT-19 Ends
			Dbg('Outside loop');
		END IF; 
		--IF online check
		--FCIS_14.4.0.0.0$HSBC_MINT :: Sprint_20 :: GLOBALTA - 3443 :: Bikrant Amrit :: 31-Mar-2021 :: Stars
		/* 
		--FCIS_14.4.0.0.0$HSBC_MINT :: Sprint_20 :: GLOBALTA - 554 :: Bikrant Amrit :: 19-Mar-2021 :: Starts
		dbg(pkgKeyString);
		dbg('will delete the txn');
		IF ipfundid IS NULL THEN
			dbg('ipfundid is NULL');
			FOR EACHTXNS IN C_CONFRED LOOP
				DELETE FROM CORPORATEACTIONSDETAILLOGTBL WHERE KEYSTRING = pkgKeyString AND CODE = EACHTXNS.TRANSACTIONNUMBER AND SERIALNUMBER = 2 ;
				DBG('ROW DELETED FOR UNALLOTED 03  '||SQL%ROWCOUNT||' TXN NUMBER '||EACHTXNS.TRANSACTIONNUMBER);
				DELETE FROM CORPORATEACTIONSDETAILLOGTBL WHERE KEYSTRING = pkgKeyString AND CODE = EACHTXNS.TRANSACTIONNUMBER AND SERIALNUMBER = 10 ;
				DBG('ROW DELETED FOR CON RED '||SQL%ROWCOUNT||' TXN NUMBER '||EACHTXNS.TRANSACTIONNUMBER);
				dbg('Rows Deleted '||SQL%ROWCOUNT);
			END LOOP;
		END IF;
			--FCIS_14.4.0.0.0$HSBC_MINT :: Sprint_20 :: GLOBALTA - 554 :: Bikrant Amrit :: 19-Mar-2021 :: Ends
			 */
			--FCIS_14.4.0.0.0$HSBC_MINT :: Sprint_20 :: GLOBALTA - 3443 :: Bikrant Amrit :: 31-Mar-2021 :: Ends
		RETURN TRUE;
	EXCEPTION
		--FCIS_14.4.0.0.0$HSBCHK_R18.x : SONAR CHANGES : SPRINT 3.3 ::  M S Pooja Yadav :: 13-Aug-2021 :: Starts
		WHEN NO_DATA_FOUND THEN 
			dbg('NO DATA');
		--FCIS_14.4.0.0.0$HSBCHK_R18.x : SONAR CHANGES : SPRINT 3.3 ::  M S Pooja Yadav :: 13-Aug-2021 :: Ends
		WHEN OTHERS THEN
			pkgError.ErrorCode   := 'E-SQLERR';
			pkgError.TableName   := NULL;
			pkgError.Description := substr(SQLERRM, 1, 255);
			pkgError.ErrorNumber := 20054;
			tblCorpMsg.DELETE;
			RETURN FALSE;
	END sfSpecificChecks;
	--FCIS_12.1.0.0.0$HSBCHK_R1 :: Corporate Actions :: Salonee :: 20-Apr-2016 :: End

BEGIN
	--9NT1588_FCIS_12.0.1.0.0_SUPPORT_SFR#17353994
	DBG('Inside spCorporateActCheck_h_Custom');
	BEGIN
		SELECT user_language INTO pkgUserLang FROM smtbs_user WHERE user_id = ipUserID;
	
	EXCEPTION
		WHEN NO_DATA_FOUND THEN
			pkgUserLang := 'ENG';
		--FCIS_14.4.0.0.0$HSBCHK_R18.x : SONAR CHANGES : SPRINT 3.3 ::  M S Pooja Yadav :: 13-Aug-2021 :: Starts
		WHEN OTHERS THEN
			pkgUserLang := 'ENG';
		--FCIS_14.4.0.0.0$HSBCHK_R18.x : SONAR CHANGES : SPRINT 3.3 ::  M S Pooja Yadav :: 13-Aug-2021 :: Ends
	END;

	FOR recCorpMsg IN c_CorpMsg
	LOOP
		tblCorpMsg(recCorpMsg.SerialNumber) := recCorpMsg;
	END LOOP;

	IF tblCorpMsg.COUNT = 0 THEN
		pkgError.ErrorCode   := 'e-corpmsgdata';
		pkgError.TableName   := 'CorporateActionsChecksMsgTbl';
		pkgError.Description := 'no data found in corporate action validation information system';
		pkgError.ErrorNumber := 20632;
		RAISE failure;
	END IF;

	DBG('going to call sfSpecificChecks in spCorporateActCheck_h_Custom');
	IF NOT sfSpecificChecks THEN
		DBG('failed in sfSpecificChecks in spCorporateActCheck_h_Custom');
		RAISE Failure;
	END IF;
	--FCIS_12.4.0.0.0$HSBC_MINT :: Sprint3.2 :: GLOBALTA - 1641 :: Manish Agrawal :: 30-Jul-2021 :: Starts
	DBG('BEFORE  C_CAMASTER ipFundID '||ipFundID);
	FOR EACHMASTER IN C_CAMASTER LOOP
		--FCIS_12.4.0.0.0$HSBC_MINT :: Sprint3.3 :: GLOBALTA - 6067 :: Manish Agrawal :: 10-Aug-2021 :: Starts
		--PKGFUNDID := ipFundID;
		PKGFUNDID := NVL(ipFundID,EACHMASTER.NEWFUNDID);
		pkgCaMaster:=EACHMASTER;
		--FCIS_12.4.0.0.0$HSBC_MINT :: Sprint3.3 :: GLOBALTA - 6067 :: Manish Agrawal :: 10-Aug-2021 :: Ends
		DBG('INSIDE C_CAMASTER');
		FOR EACHDETAILFUND IN C_CADETAIL(EACHMASTER.NEWFUNDID) LOOP
			--FCIS_12.4.0.0.0$HSBC_MINT :: Sprint3.3 :: GLOBALTA - 6067 :: Manish Agrawal :: 10-Aug-2021 :: Starts
			PKGFUNDID := EACHDETAILFUND.OLDFUNDID;
			pkgCaDetail:=EACHDETAILFUND;
			--FCIS_12.4.0.0.0$HSBC_MINT :: Sprint3.3 :: GLOBALTA - 6067 :: Manish Agrawal :: 10-Aug-2021 :: Ends
			IF NOT SFNEWCHECKFORFUNDMERGER_custom(EACHMASTER.NEWFUNDID,
												EACHDETAILFUND.OLDFUNDID, 
												EACHMASTER.ACTIONDATE, 
												EACHMASTER.SERIALNO) THEN
				RAISE FAILURE;
			END IF;
		END LOOP;
	END LOOP;
	--FCIS_12.4.0.0.0$HSBC_MINT :: Sprint3.2 :: GLOBALTA - 1641 :: Manish Agrawal :: 30-Jul-2021 :: Ends
	
	DBG('FCIS8.1 end calling sfSpecificChecks in spCorporateActCheck_h_Custom');

	UPDATE AsyncProcessTbl SET ActivityFlag = 'U' WHERE Activity = 'CORPVALIDATION';
	DBG('FCIS8.1 After update-->');

	Dbg('I-SUCCESS');
	spInsertResultTbl('I-SUCCESS', NULL, 'Activity Completed', 'spCorporateActCheck_h_Custom', ipKeyString, 20056, NULL);

	tblCorpMsg.DELETE;
	opErrorCode := 'I-SUCCESS';

	COMMIT;
	RETURN;
EXCEPTION

	WHEN Failure THEN
		ROLLBACK;
	
		UPDATE AsyncProcessTbl SET ActivityFlag = 'E' WHERE Activity = 'CORPVALIDATION';
	
		spInsertResultTbl(pkgError.ErrorCode,
						  pkgError.TableName,
						  pkgError.Description,
						  'spCorporateActCheck_h_Custom',
						  ipKeyString,
						  NVL(pkgError.ErrorNumber, 20054),
						  NULL);
		tblCorpMsg.DELETE;
		opErrorCode := NVL(pkgError.ErrorCode, 'I-FAIL');
		COMMIT;
		RETURN;
	
	WHEN OTHERS THEN
		ROLLBACK;
		Dbg('Inside Others: ' || SUBSTR(SQLERRM, 1, 255));
		UPDATE AsyncProcessTbl SET ActivityFlag = 'E' WHERE Activity = 'CORPVALIDATION';
	
		pkgError.ErrorCode   := 'E-SQLERR';
		pkgError.TableName   := NULL;
		pkgError.Description := SUBSTR(SQLERRM, 1, 255);
		pkgError.ErrorNumber := 20054;
	
		spInsertResultTbl(pkgError.ErrorCode,
						  pkgError.TableName,
						  pkgError.Description,
						  'spCorporateActCheck_h_Custom',
						  ipKeyString,
						  NVL(pkgError.ErrorNumber, 20054),
						  NULL);
	
		tblCorpMsg.DELETE;
		opErrorCode := 'I-FAIL';
		RETURN;
END spCorporateActCheck_h_Custom;
/
