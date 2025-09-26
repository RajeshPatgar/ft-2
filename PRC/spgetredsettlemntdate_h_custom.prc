create or replace PROCEDURE spGetRedSettlemntDate_h_custom

(
ipFundID          IN     GENERALOPERATINGRULESTBL.FUNDID%TYPE,
ipTXNCcy          IN     CURRENCYTBL.CURRENCYCODE%TYPE,
ipTransactionDate IN     CONSOLIDATEDTXNTBL.TRANSACTIONDATE%TYPE,
ipPaymentLag      IN     TXNPROCESSINGRULESTBL.PAYMENTLAG%TYPE,
ipModuleID        IN     MODULEPROFILETBL.MODULEID%TYPE,
opSettlementDate  IN	 OUT CONSOLIDATEDTXNTBL.SETTLEMENTDATE%TYPE,
opErrorCode       OUT    SPRESULTTBL.ERRORCODE%TYPE,
opErrorMsg        OUT    SPRESULTTBL.DESCRIPTION%TYPE,
ipCalledFrom		IN	Varchar2 := Null)
AS


tAMCID            FUNDDEMOGRAPHICSTBL.AMCID%TYPE;
tFBC	          FUNDDEMOGRAPHICSTBL.FUNDBASECURRENCY%type;
tNextworkDate     CONSOLIDATEDTXNTBL.TRANSACTIONDATE%TYPE;
--tFUNDGROUP		  FUNDDEMOGRAPHICSTBL.FUNDGROUP%Type;
tCurrDate		  Date;
tSettlementDate_HKD		  Date;
tSettlementDate_FBC		  Date;
tSettlementDate_TBC		  Date;
tempTransactionDate date;
tWrkingCntr   number := 0;
ENTITYLISTTBL     pkgswifttxnupload_h_custom.entitylisttbltype;
tMMFFUND	  GeneralOperatingRulesTbl.MMFFUND%TYPE;
tCalledFrom Varchar2(10) := Null;
-- TAO J2EE :: Khushi :: SubTA_GlobalOrder :: 02-Jul-2024 :: Starts
--tLegalEntity FUNDDEMOGRAPHICSTBL.LegalEntity%TYPE;
--tLegEnt 	FUNDDEMOGRAPHICSTBL.LegalEntity%TYPE;
tManagementCompany FUNDCUSTOMINFOTBL_CUSTOM.MANAGEMENTCOMPANY%TYPE;
tManco 	FUNDCUSTOMINFOTBL_CUSTOM.MANAGEMENTCOMPANY%TYPE;
-- TAO J2EE :: Khushi :: SubTA_GlobalOrder :: 02-Jul-2024 :: Ends
PROCEDURE dbg(p_msg VARCHAR2) IS
	        l_msg VARCHAR2(32767);
	        l_len NUMBER := 0;
	        l_ind NUMBER := 1;
	    BEGIN
	        l_msg := 'spGetRedSettlemntDate_h_custom ==>' || p_msg;
	        IsDebug.WriteLine(l_msg);
	END dbg;

BEGIN

BEGIN
Dbg('--------------- Into spGetRedSettlemntDate_h_custom -------------------------');
Dbg('Select FBC and AMCID for the fund  '||ipFundID);

	-- TAO J2EE :: Khushi :: SubTA_GlobalOrder :: 02-Jul-2024 :: Starts
    /*SELECT AMCID, FUNDBASECURRENCY,LegalEntity--,FUNDGROUP
    INTO tAMCID, tFBC,tLegalEntity--,tFUNDGROUP
      FROM FUNDDEMOGRAPHICSTBL
     WHERE FUNDID = ipFundID AND LATESTRULE <> 0;*/
	
	SELECT AMCID, FUNDBASECURRENCY,ManagementCompany
	INTO tAMCID, tFBC,tManagementCompany
	FROM FUNDDEMOGRAPHICSTBL fd, FUNDCUSTOMINFOTBL_CUSTOM fc
	WHERE fd.FundId = ipFundID 
	AND fd.LATESTRULE <> 0
	AND fd.Auth_Stat = 'A'
	AND fd.FundId = fc.FundId
	AND fd.RuleEffectiveDate = fc.RuleEffectiveDate;
	-- TAO J2EE :: Khushi :: SubTA_GlobalOrder :: 02-Jul-2024 :: Ends

Dbg('AMCID   '|| tAMCID);
Dbg('FUNDBASECURRENCY FBC  '||tFBC);


EXCEPTION
WHEN NO_DATA_FOUND THEN
     opErrorCode := 'E-INVALID';
     opErrorMsg  := 'INVALID FUNDID';
     Dbg('INVALID FUNDID');
     RETURN;
END;
-- TAO J2EE :: Khushi :: SubTA_GlobalOrder :: 02-Jul-2024 :: Starts
/*SELECT 	PARAMVALUE INTO tLegEnt 
FROM 	PARAMSTBL 
WHERE 	PARAMCODE = 'BSLEGALENTITY'  
AND 	PARAMTEXT = 'BS_UT' 
AND 	ParamLanguage = (SELECT LanguageCode FROM LangSupportTbl WHERE DefaultLang <> 0);

IF tLegalEntity = tLegEnt THEN*/
tManco := pkgCustomUtils_Custom.sfGetManagementCompany('UT');
IF tManagementCompany = tManco THEN
-- TAO J2EE :: Khushi :: SubTA_GlobalOrder :: 02-Jul-2024 :: Ends
   Dbg('IN JF FUND BLOCK ');
      Dbg('gijo - Fund belongs to HKGAMC and Transaction Date is '||ipTransactionDate);
	tempTransactionDate := ipTransactionDate + 1;
	while tWrkingCntr < ipPaymentLag
	loop

		If tWrkingCntr >= ipPaymentLag then
				exit;
		End if;

		IF not((sfFmgIsHoliDay(To_Char(tempTransactionDate,'DD-MON-YYYY'),'HKD','Y')) OR (sfFmgIsHoliDay(To_Char(tempTransactionDate,'DD-MON-YYYY'),tFBC,'Y')))
		THEN
			tWrkingCntr := tWrkingCntr + 1 ;
		end if;

		tempTransactionDate := tempTransactionDate + 1 ;

	end loop;

   	opSettlementDate := tempTransactionDate - 1;
   Dbg('IN JF FUND BLOCK opSettlementDate Finally :'||opSettlementDate);
	   BEGIN
	   		SELECT	MMFFUND
	   		INTO	tMMFFUND
	   		FROM	GeneralOperatingRulesTbl
	   		WHERE	FundID = ipFundID
	   		AND		RuleEffectiveDate = (SELECT	Max(RuleEffectiveDate)
	   									 FROM	FundDemographicsTbl
	   									 WHERE	FundID	= ipFundID
	   									 AND	LatestRule <> 0
	   									);
	   EXCEPTION
	   	WHEN OTHERS THEN
	   		NULL;
	   END;
	   Dbg('tFBC :'||tFBC);
	   Dbg('tMMFFUND :'||tMMFFUND);
	   IF tFBC = 'HKD' AND NVL(tMMFFUND,'~') = 1 THEN
		   Dbg('Adding +1 day to the settlement date');
		   If ipTXNCcy in ('JPY','AUD','SGD','NZD') Then
		      Dbg('Inside currency : JPY,AUD,SGD,CNY,NZD');
				opSettlementDate	:=	opSettlementDate + 1;
		   End If;

	   END IF;
   tNextworkDate := opSettlementDate;


   ENTITYLISTTBL(1).ENTITYID := 'HKD';
   ENTITYLISTTBL(2).ENTITYID := tFBC;
   ENTITYLISTTBL(3).ENTITYID := ipTXNCcy;


   ENTITYLISTTBL(1).ENTITYTYPE := 'Y';
   ENTITYLISTTBL(2).ENTITYTYPE := 'Y';
   ENTITYLISTTBL(3).ENTITYTYPE := 'Y';

ELSE
   DBMS_OUTPUT.PUT_LINE('NON JF FUND BLOCK ');


   Dbg('gijo - Fund belongs to LUXAMC and Transaction Date is '||ipTransactionDate);
	tCalledFrom := Null;

	
	tCalledFrom := ipCalledFrom; --Manisha 
	If NVL(tCalledFrom, '~') = '~' Then
	tempTransactionDate := ipTransactionDate + 1;

	while tWrkingCntr < ipPaymentLag
	loop
		If tWrkingCntr >= ipPaymentLag then
			exit;
		End if;

		IF not((sfFmgIsHoliDay(To_Char(tempTransactionDate,'DD-MON-YYYY'),'HKD','Y')) OR (sfFmgIsHoliDay(To_Char(tempTransactionDate,'DD-MON-YYYY'),tFBC,'Y'))) THEN
			tWrkingCntr := tWrkingCntr + 1 ;
		end if;

		tempTransactionDate := tempTransactionDate + 1 ;
	end loop;

   	opSettlementDate := tempTransactionDate - 1;

	tNextworkDate := opSettlementDate;

	Dbg('gijo - IN LUX FUND BLOCK - before calling SPFMGGETCMNWRKDATE_H_CUSTOM - opSettlementDate :'||opSettlementDate);

   ENTITYLISTTBL(1).ENTITYID := 'HKD';
   ENTITYLISTTBL(2).ENTITYID := tFBC;
   ENTITYLISTTBL(3).ENTITYID := ipTXNCcy;

   ENTITYLISTTBL(1).ENTITYTYPE := 'Y';
   ENTITYLISTTBL(2).ENTITYTYPE := 'Y';
   ENTITYLISTTBL(3).ENTITYTYPE := 'Y';
	ElsIf NVL(tCalledFrom, '~') = 'GO' Then

		Dbg('before calling SPFMGGETNEXTWORKDATE for AMC id currency   '||tAMCID);

		--SPFMGGETNEXTWORKDATE(ipTransactionDate,ipPaymentLag,tNextworkDate,opErrorCode,opErrorMsg, ipModuleID,tAMCID , 'M');
		-- TAO J2EE :: Khushi :: SubTA_GlobalOrder :: 02-Jul-2024 :: Starts
		--SPFMGGETNEXTWORKDATE(ipTransactionDate,ipPaymentLag,tNextworkDate,opErrorCode,opErrorMsg, ipModuleID,tLegalEntity , 'L');
		--SPFMGGETNEXTWORKDATE(ipTransactionDate,ipPaymentLag,tNextworkDate,opErrorCode,opErrorMsg, ipModuleID,tManagementCompany ,'D');
		SPFMGGETNEXTWORKDATE(ipTransactionDate,ipPaymentLag,tNextworkDate,opErrorCode,opErrorMsg, ipModuleID,tManagementCompany ,'f');
		-- TAO J2EE :: Khushi :: SubTA_GlobalOrder :: 02-Jul-2024 :: Ends

		IF opErrorCode <> 'I-SUCCESS' THEN
		Dbg('failed in SPFMGGETNEXTWORKDATE');
		  RETURN;
		END IF;

		Dbg('After calling SPFMGGETNEXTWORKDATE for AMC id currency  '||tNextworkDate);

		ENTITYLISTTBL(1).ENTITYID := tFBC;
		ENTITYLISTTBL(2).ENTITYID := ipTXNCcy;
		--ENTITYLISTTBL(3).ENTITYID := tAMCID;
		-- TAO J2EE :: Khushi :: SubTA_GlobalOrder :: 02-Jul-2024 :: Starts
		--ENTITYLISTTBL(3).ENTITYID := tLegalEntity;
		ENTITYLISTTBL(3).ENTITYID := tManagementCompany;
		-- TAO J2EE :: Khushi :: SubTA_GlobalOrder :: 02-Jul-2024 :: Ends
		
		ENTITYLISTTBL(1).ENTITYTYPE := 'Y';
		ENTITYLISTTBL(2).ENTITYTYPE := 'Y';
		--ENTITYLISTTBL(3).ENTITYTYPE := 'M';
		-- TAO J2EE :: Khushi :: SubTA_GlobalOrder :: 02-Jul-2024 :: Starts
		--ENTITYLISTTBL(3).ENTITYTYPE := 'L';
		--ENTITYLISTTBL(3).ENTITYTYPE := 'D';
		ENTITYLISTTBL(3).ENTITYTYPE := 'f';
		-- TAO J2EE :: Khushi :: SubTA_GlobalOrder :: 02-Jul-2024 :: Ends
   Else
		Dbg('tCalledFrom can be Null or GO only');
		Return;
   End If;
END IF;
 
 
   Dbg('before calling SPFMGGETCMNWRKDATE_H_CUSTOM for the next working date after '||tNextworkDate);

   SPFMGGETCMNWRKDATE_H_CUSTOM(ENTITYLISTTBL, tNextworkDate , opSettlementDate ,opErrorCode ,opErrorMsg);
   IF opErrorCode <> 'I-SUCCESS' THEN
    dbg('backtrace-->'||DBMS_UTILITY.FORMAT_ERROR_BACKTRACE);
    Dbg('failed in SPFMGGETCMNWRKDATE_H_CUSTOM');
      RETURN;
   END IF;
/*--Manisha Commented
--If tFUNDGROUP in ('LTHKBDM', 'MTHEND', 'LTFDWDM','WKEND') Then
		If opSettlementDate < pkgglobal.Appdate Then
			opSettlementDate	:=	pkgglobal.Appdate;
		End If;
--End If;
*/
   Dbg(' After calling SPFMGGETCMNWRKDATE_H_CUSTOM  '||opErrorCode);
   Dbg(' Final Settlement date is   '||opSettlementDate);
   IF opErrorCode <> 'I-SUCCESS' THEN
    Dbg('failed in SPFMGGETCMNWRKDATE_H_CUSTOM ');
      RETURN;
   END IF;
   opErrorCode := 'I-SUCCESS';
   opErrorMsg := 'I-SUCCESS';
Dbg('I_SUCCESS');

END spGetRedSettlemntDate_h_custom ;
/