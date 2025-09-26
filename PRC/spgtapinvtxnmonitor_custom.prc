CREATE OR REPLACE PROCEDURE SPGTAPINVTXNMONITOR_CUSTOM(
       ipFromDate		IN DATE
       ,ipToDate		IN DATE
       ,ipInvestorType	IN VARCHAR2
	   ,ipmodleid IN VARCHAR2  --Newly added by Sujith Gopi to compensate the Defaultstbl pick up.
       ,ipCalledFrom     In VARCHAR2 DEFAULT NULL
       ) IS


 /***************************************************************************
** Procedure Name	   	   	: SPGTAPINVTXNMONITOR_CUSTOM
** Written by              	: AnushaV
** Date of creation        	: 20/12/2010

**  Description				:  This Proc. generates an extraction for GTAP Investor Transaction Monitoring
**
**  This source is part of the Oracle FLEXCUBE Investor Services Software System
**  and is copyrighted by Oracle Financial Services Software Limited.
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
**  Copyright (c) 2015 by
**  Oracle Financial Services Software Limited.
**  Change Log:
**************
**  Changed by				:Usha K N
**  Change date				:02-Dec-2013
**  Reason					:IFS-ORA692 :: FCIS 6.5.0.0.0$HSBCHK_R43
**  Changed by				:Vijay Kumar V
**  Change date				:24-Nov-2014
**  Reason					:As per user request removing some of the newly added functionality as part CRF2630 as  QC#13708

**	Changed by          	:   Sujith.M.G
**	Change Date         	:   08-FEB-2016
**	Change Reason       	:   HSBC J2EE Upgrade
*****************************************************************************/
		pkgDatetoday		sysparamtbl.Datetoday%TYPE;
		pkgKeyString     	SPRESULTTBL.KeyString%TYPE;
		pkgError         	SpResultTbl%ROWTYPE;
		pkgAmounttoCompare	NUMBER ;
		pkgtxnamt			NUMBER;
		tlinktxnnum      	VARCHAR2(16);
		pkgRedNAV          	NUMBER;
		pkgsubnav          	NUMBER;
		pkgtxnnum           CONSOLIDATEDTXNTBL.TransactionNumber%type;

		Type  V_pkgfundid   		IS TABLE  	OF	VARCHAR2(6) INDEX BY BINARY_INTEGER;
		Type  V_pkgfrompricedate    IS TABLE 	OF 	CONSOLIDATEDTXNTBL.FromPriceDate%type INDEX BY BINARY_INTEGER;
		Type  V_pkgtxnnum   		IS TABLE  	OF	CONSOLIDATEDTXNTBL.TransactionNumber%type  INDEX BY BINARY_INTEGER;
		--Sandip@HSBC/QC6810/3106
		Type  V_Maker_Dt_STAMP   		IS TABLE  	OF	CONSOLIDATEDTXNTBL.Maker_DT_STAMP%type  INDEX BY BINARY_INTEGER;
		--Sandip@HSBC/QC6810/3106

		pkgfundid             V_pkgfundid;
		pkgfrompricedate  V_pkgfrompricedate;
		pkgtxnnumber           V_pkgtxnnum;
		--Sandip@HSBC/QC6810/3106
		PkgMaker_Dt_STAMP           V_Maker_Dt_STAMP;
		--Sandip@HSBC/QC6810/3106

		--Sandip@HSBC/6601
		tcountInsert           Number(1) :=0;
		I                      GTAPINVTXNCRITERIATBL_CUSTOM.PERIOD%TYPE;
		PkModuleid             defaultstbl.fpkey%TYPE;
		tPrevWorkingdate       DATE;
		tFinalDatestring       Varchar2(20000);
		tCount                 Number(5);
		tDate                  Date;
		blnFundholiday         boolean :=False;
		PkgPreviousDate        Date;
       --Sandip@HSBC/6601
		--IFS-ORA692 :: FCIS 6.5.0.0.0$HSBCHK_R43 :: Usha :: 2-Dec-2013:: start
		--redemption criteria 5 start
		t_count number:=0;
		tPriceDate Date;
		tfundid funddemographicstbl.fundid%type;
		--Vijay@HSBC UAT/QC13708/5030 Starts
		--CURSOR c_redemtionCrt5(ipUnitholderId unitholdertbl.unitholderid%type)
		--is
		--select a.transactionnumber txnNumber,
		--		a.linktransactionnumber linkTxnNumber
		--		from ageingtbl a
		--		where substr(a.transactionnumber, 0, 2) = '03'
		--		and substr(a.linktransactionnumber, 0, 2) = '02'
		--		and a.unitholderid = ipUnitholderID
		--		and   a.linktransactionnumber in
		--		(SELECT transactionnumber FROM
		--			(
		--			 SELECT	transactionnumber	,transactionmode,txn_save_time,amountapplied,unitsapplied,
		--			 fundid,RANK() OVER (ORDER BY nvl(txn_save_time,Maker_Dt_STAMP) ASC,transactionnumber ASC) savetime_rank
		--			 FROM
		--						(
		--							SELECT	transactionnumber	,transactionmode,txn_save_time,amountapplied,unitsapplied,fundid,Maker_Dt_STAMP
		--							FROM	CONSOLIDATEDTXNTBL where unitholderid = ipUnitholderID
		--							AND Transactiontype = '02'
		--							AND oldtransactionnumber is NULL
		--						)  X
		--			 ) d1
		--		     WHERE d1.savetime_rank = 1
		--		 );

		--CURSOR c_TxnAmountCrt5(
		--						ipTransactionNumber consolidatedtxntbl.transactionnumber%type
		--						) IS
		--	SELECT  DECODE(TRANSACTIONMODE,'A',
		--			NVL(B.amountapplied,
		--			(
		--			Select STRING_VALUE from
		--			TABLE(STR.split_pipe(
		--			sfGetExchAmount
		--			(
		--			B.TransactionCurrency
		--			,c.Fundbasecurrency
		--			,B.Transactioncurrencyamount
		--			,NULL
		--			,C.Fundid
		--			,NULL
		--			),'~'))
		--			where Rownum<= 1)
		--			)
		--			,B.unitsapplied * A.declarednav) AS ttxnamt
		--	FROM  FUNDPRICEHDRTBL A,CONSOLIDATEDTXNTBL B,Funddemographicstbl c
		--	WHERE  A.FUNDID = B.FUNDID
		--	AND  C.Fundid=B.FUNDID
		--	AND  C.LatestRule<>0
		--	AND  C.AuthType='A'
		--	AND  A.FUNDID=b.FUNDID AND  a.latestprice <> 0
		--	AND  a.Authtype = 'A' AND  b.oldtransactionnumber is null
		--	/*AND  b.Maker_Dt_STAMP = pkgDatetoday*/ AND  B.transactionnumber = iptransactionnumber and b.reftype <> 'RE';

		--pkgSubAmounttoCompare consolidatedtxntbl.amountapplied%type;
		--pkgRedAmttoCompare consolidatedtxntbl.amountapplied%type;
		--redemption criteria 5 end
		--redemption criteria 6 start
		--CURSOR c_fundid(ipUnitholderId unitholdertbl.unitholderid%type)
		--is
		--	select fundid from unitholderfundtbl
		--	where unitholderid=ipUnitholderId;

		--CURSOR c_TxnAmountRed(
		--					ipUHId 		VARCHAR2
		--					,iptxntype 	VARCHAR2
		--					,ipFundid    Funddemographicstbl.Fundid%type:= NULL
		--					) IS
		--SELECT  TransactionNumber,SUM(DECODE(TRANSACTIONMODE,'A',
		--		NVL(B.amountapplied,
		--		(
		--		Select STRING_VALUE from
		--		TABLE(STR.split_pipe(
		--		sfGetExchAmount
		--		(
		--		B.TransactionCurrency
		--		,c.Fundbasecurrency
		--		,B.Transactioncurrencyamount
		--		,NULL
		--		,C.Fundid
		--		,NULL
		--		),'~'))
		--		where Rownum<= 1)
		--		)
		--		,B.unitsapplied * A.declarednav)) AS ttxnamt
		--FROM  FUNDPRICEHDRTBL A,CONSOLIDATEDTXNTBL B,Funddemographicstbl c
		--WHERE  A.FUNDID = B.FUNDID AND  b.unitholderid = ipUHId
		--AND  C.Fundid=NVL(ipFundid,A.FUNDID)
		--AND  C.LatestRule<>0
		--AND  C.AuthType='A'
		--AND  A.FUNDID=NVL(ipFundid,A.FUNDID) AND  a.latestprice <> 0
		--AND  a.Authtype = 'A' AND  b.oldtransactionnumber is null
		--/*AND  b.Maker_Dt_STAMP = pkgDatetoday*/ AND  B.TRANSACTIONTYPE = iptxntype /*and b.reftype <> 'RE'*/
		--Group by TransactionNumber;
		--redemption criteria 6 end
		--Vijay@HSBC UAT/QC13708/5030 Ends
		--IFS-ORA692 :: FCIS 6.5.0.0.0$HSBCHK_R43 :: Usha :: 2-Dec-2013:: end
    -- Cursor to fetch the UHID's and criterion for a given investor type
    CURSOR c_unitholderid (ipInvestorType	VARCHAR2) IS
    	/*SELECT	a.unitholderid AS tUHID
		    			,b.*
		      	FROM	UNITHOLDERADDINFOTBL a
		      			,GTAPINVTXNCRITERIATBL_CUSTOM b
		      			WHERE 	NVL(a.otherinfo29,'SL') = ipInvestorType---Ashok@HSBC FCIS6.5 UAT/2850-OtherInfo number change
		      			--AND	a.authrejectstatus = 'A'
		      			AND NVL(a.otherinfo29,'SL')  = b.Investortype---Ashok@HSBC FCIS6.5 UAT/2850-OtherInfo number change
		      			AND NOT (B.CRITERIATYPE='SUBSCRIPTION' AND B.CRITERIANUMBER IN ('1','2'))
		      			--Sandip@HSBC UAT/3106
						    AND EXISTS (  Select 1 From Unauthconsolidatedtxntbl X
									 Where X.Unitholderid = a.Unitholderid
									 AND   Maker_Dt_STAMP    = pkgDatetoday)
		 UNION ALL */ -- Comment As part of HSBC Upgrade Unauthconsolidatedtxntbl does not exists
		 SELECT a.unitholderid AS tUHID, b.*
			  FROM UNITHOLDERADDINFOTBL a, GTAPINVTXNCRITERIATBL_CUSTOM b
			 WHERE NVL(a.otherinfo29, 'WL') = ipInvestorType ---Ashok@HSBC FCIS6.5 UAT/2850-OtherInfo number change
				  --AND  a.authrejectstatus = 'A'
			   AND NVL(a.otherinfo29, 'W') = b.Investortype ---Ashok@HSBC FCIS6.5 UAT/2850-OtherInfo number change
			   AND NOT(B.CRITERIATYPE = 'SUBSCRIPTION' AND B.CRITERIANUMBER IN ('1', '2'))
			   --FCIS_12.1.0.0.0$HSBCHK_R1 :: ITR1 :: #294 :: Jaspreet Singh :: 10-SEP-2016 :: starts
			   /* AND EXISTS (Select 1 From consolidatedtxntbl X Where X.Unitholderid = a.Unitholderid	AND to_date(Maker_Dt_STAMP) = pkgDatetoday); */
			   AND EXISTS (Select 1 From consolidatedtxntbl X Where X.Unitholderid = a.Unitholderid
               --FCIS_14.6.0.0$HSBCHK :: Amanullakhan :: Maker and Checker Date Time changes  :: :: 24-Jan-2023 :: Start
               --Changing from Maker_dt_stamp to txn_auth_time as txn_auth_time will have app date and maker_dt_stamp will have server date			   
			   --AND to_date(Maker_Dt_STAMP) = pkgDatetoday
               AND to_date(TXN_AUTH_TIME) = pkgDatetoday	
               --FCIS_14.6.0.0$HSBCHK :: Amanullakhan :: Maker and Checker Date Time changes  :: :: 24-Jan-2023 :: Ends			   
			   AND X.Auth_Stat='A');
			   --FCIS_12.1.0.0.0$HSBCHK_R1 :: ITR1 :: #294 :: Jaspreet Singh :: 10-SEP-2016 :: ends
      	       --Sandip@HSBC UAT/3106

	CURSOR c_unitholderFundCur(
			ipInvestorType	VARCHAR2
			) IS

			SELECT	a.unitholderid AS tUHID,
						b.*,
						C.Fundid
			FROM	UNITHOLDERADDINFOTBL a,
					GTAPINVTXNCRITERIATBL_CUSTOM b,
					Consolidatedtxntbl C
			WHERE 	NVL(a.otherinfo29,'WL')  = ipInvestorType
			--AND	a.authrejectstatus = 'A'    --HSBC Upgrade
			AND NVL(a.otherinfo29,'WL')  = b.Investortype
			AND A.Unitholderid=C.Unitholderid
			AND B.CRITERIATYPE='SUBSCRIPTION'
			AND B.CRITERIANUMBER IN ('1','2')
			--FCIS_14.6.0.0$HSBCHK :: Amanullakhan :: Maker and Checker Date Time changes  :: :: 24-Jan-2023 :: Start
            --Changing from Maker_dt_stamp to txn_auth_time as txn_auth_time will have app date and maker_dt_stamp will have server date
			--AND to_Date(C.Maker_Dt_STAMP)=pkgDatetoday
			AND to_Date(C.TXN_AUTH_TIME)=pkgDatetoday
			--FCIS_14.6.0.0$HSBCHK :: Amanullakhan :: Maker and Checker Date Time changes  :: :: 24-Jan-2023 :: Ends
			--FCIS_12.1.0.0.0$HSBCHK_R1 :: ITR1 :: #294 :: Jaspreet Singh :: 10-SEP-2016 :: starts
			AND C.Auth_Stat='A'
			--FCIS_12.1.0.0.0$HSBCHK_R1 :: ITR1 :: #294 :: Jaspreet Singh :: 10-SEP-2016 :: ends
			;
			/*Union
			SELECT	a.unitholderid AS tUHID
				 ,b.* , C.Fundid
			FROM	UNITHOLDERADDINFOTBL a
				   ,GTAPINVTXNCRITERIATBL_CUSTOM b,Unauthconsolidatedtxntbl C
			WHERE 	NVL(a.otherinfo29,'SL') = ipInvestorType
			--AND	a.authrejectstatus = 'A'
			AND NVL(a.otherinfo29,'SL') = b.Investortype
			AND A.Unitholderid=C.Unitholderid
			AND B.CRITERIATYPE='SUBSCRIPTION' AND B.CRITERIANUMBER IN ('1','2')
			AND C.Maker_Dt_STAMP=pkgDatetoday;*/ -- As part of HSBC Upgrade Not Unauthconsolidatedtxntbl


    --Cursor to Fetch transaction amount for Initial subscription and Redemption
    CURSOR c_TxnAmount(
    		ipUHId 		VARCHAR2
    		,iptxntype 	VARCHAR2
    		--Sandip@HSBC FCIS6.5 UAT/2850
    		,ipFundid    Funddemographicstbl.Fundid%type:= NULL
    		--Sandip@HSBC FCIS6.5 UAT/2850
    		) IS
    	SELECT	TransactionNumber,SUM(DECODE(TRANSACTIONMODE,'A',
		--Sandip@HSBC 2850/6600-start
		--B.amountapplied,
		NVL(B.amountapplied,
		(
		Select STRING_VALUE from
		TABLE(STR.split_pipe(
		SFGETEXCHAMOUNT_CUSTOM(B.TransactionCurrency,c.Fundbasecurrency,B.Transactioncurrencyamount,NULL,C.Fundid,NULL),'~'))
		where Rownum<= 1)
		)--NVL
		--Sandip@HSBC 2850/6600-End
    	,B.unitsapplied * A.declarednav)) AS ttxnamt --Sandip@HSBC FCIS6.5 UAT/2850 --TransactionNumber
    	FROM	FUNDPRICEHDRTBL A
    			,CONSOLIDATEDTXNTBL B
    			,Funddemographicstbl c
    	WHERE	A.FUNDID = B.FUNDID
    			AND	b.unitholderid = ipUHId
    			--Sandip@HSBC FCIS6.5 UAT/2850
    			AND A.FUNDID=NVL(ipFundid,A.FUNDID)
    			--Sandip@HSBC FCIS6.5 UAT/2850
    			AND  a.latestprice <> 0
    			AND  a.ONCE_AUTH = 'Y' -- Hsbc Upgrade
				And  a.RECORD_STAT ='O'
				--Sandip@HSBC 2850/6600-start
				AND  C.Fundid = NVL(ipFundid,A.FUNDID)
				AND  C.LatestRule <> 0
				AND  C.ONCE_AUTH = 'Y' -- Hsbc Upgrade
				And  C.RECORD_STAT = A.RECORD_STAT
				--Sandip@HSBC 2850/6600-End
    			AND  b.oldtransactionnumber is null
				--FCIS_14.6.0.0$HSBCHK :: Amanullakhan :: Maker and Checker Date Time changes  :: :: 24-Jan-2023 :: Start
                --Changing from Maker_dt_stamp to txn_auth_time as txn_auth_time will have app date and maker_dt_stamp will have server date
    			--AND  to_Date(b.Maker_Dt_STAMP) = pkgDatetoday--Ashok@HSBC FCIS6.5 UAT/2850--DealingDate to Maker_Dt_STAMP -- Hsbc Upgrade
				AND  to_Date(b.TXN_AUTH_TIME) = pkgDatetoday
				--FCIS_14.6.0.0$HSBCHK :: Amanullakhan :: Maker and Checker Date Time changes  :: :: 24-Jan-2023 :: Ends
    			AND  B.TRANSACTIONTYPE = iptxntype
    			--Sandip@HSBC FCIS6.5 UAT/2850 --TransactionNumber
				--FCIS_12.1.0.0.0$HSBCHK_R1 :: ITR1 :: #294 :: Jaspreet Singh :: 10-SEP-2016 :: starts
				AND B.Auth_Stat='A'
				--FCIS_12.1.0.0.0$HSBCHK_R1 :: ITR1 :: #294 :: Jaspreet Singh :: 10-SEP-2016 :: ends
    			Group by TransactionNumber; --Sandip@HSBC FCIS6.5 UAT/2850 --TransactionNumber
		/*UNION
     	SELECT	TransactionNumber,SUM(DECODE(TRANSACTIONMODE,'A',
		--Sandip@HSBC 2850/6600-start
		--B.amountapplied,
		NVL(B.amountapplied,
		(
		Select STRING_VALUE from
		TABLE(STR.split_pipe(
		sfGetExchAmount
		(
		B.TransactionCurrency
		,c.Fundbasecurrency
		,B.Transactioncurrencyamount
		,NULL
		,C.Fundid
		,NULL
		),'~'))
		where Rownum<= 1)
		)--NVL
		--Sandip@HSBC 2850/6600-End

     	,B.unitsapplied * A.declarednav)) AS ttxnamt
      	FROM 	FUNDPRICEHDRTBL A
      			,UNAUTHCONSOLIDATEDTXNTBL B
      			,Funddemographicstbl c
    	WHERE 	A.fundid = B.fundid
    			AND	b.unitholderid = ipUHId
    			--Sandip@HSBC FCIS6.5 UAT/2850
    			AND A.FUNDID=NVL(ipFundid,A.FUNDID)
    			--Sandip@HSBC FCIS6.5 UAT/2850
    			AND	a.latestprice <> 0
    			AND a.Authtype = 'A'
				--Sandip@HSBC 2850/6600-start
				AND  C.Fundid=NVL(ipFundid,A.FUNDID)
				AND  C.LatestRule<>0
				AND  C.AuthType='A'
				--Sandip@HSBC 2850/6600-End
    			AND	b.oldtransactionnumber IS NULL
    			AND	b.Maker_Dt_STAMP = pkgDatetoday--Ashok@HSBC FCIS6.5 UAT/2850--DealingDate to Maker_Dt_STAMP
    			AND	B.transactiontype = iptxntype
    			--Sandip@HSBC FCIS6.5 UAT/2850 --TransactionNumber
    			Group by TransactionNumber; --Sandip@HSBC FCIS6.5 UAT/2850 --TransactionNumber */ --COMMENT As part of HSBC Upgrade No UNAUTHCONSOLIDATEDTXNTBL


    --Cursor to Fetch transaction amount for Subsequent Subscriptions only.
    CURSOR c_TxnAmountSubseq(
    		ipUHId 		VARCHAR2
    		,iptxntype 	VARCHAR2
    		,ipFundid    Funddemographicstbl.Fundid%type:= NULL
    		) IS
			SELECT  TransactionNumber,SUM(DECODE(TRANSACTIONMODE,'A',
			--Sandip@HSBC 2850/6600-start
			NVL(B.amountapplied,
			(
			 Select STRING_VALUE from
			 TABLE(STR.split_pipe(
			 SFGETEXCHAMOUNT_CUSTOM
			 (
			 B.TransactionCurrency
			,c.Fundbasecurrency
			,B.Transactioncurrencyamount
			,NULL
			,C.Fundid
			,NULL
			 ),'~'))
            where Rownum<= 1)
			)--NVL
			--Sandip@HSBC 2850/6600-End
			,B.unitsapplied * A.declarednav)) AS ttxnamt
			FROM  FUNDPRICEHDRTBL A,CONSOLIDATEDTXNTBL B,Funddemographicstbl c
			WHERE  A.FUNDID = B.FUNDID AND  b.unitholderid = ipUHId
			--Sandip@HSBC 2850/6600-start
			AND  C.Fundid=NVL(ipFundid,A.FUNDID)
			AND  C.LatestRule<>0
			AND  C.ONCE_AUTH = 'Y'			 --HSBC UPGRADE
			AND  C.Record_stat ='O'
			AND  B.Allotedflag='N' --As system has to consider only unalloted transaction
			--Sandip@HSBC 2850/6600-End
			AND  A.FUNDID=NVL(ipFundid,A.FUNDID) AND  a.latestprice <> 0
			AND  A.ONCE_AUTH = 'Y'
			AND  A.RECORD_STAT = 'O' --HSBC UPGRADE
			AND  b.oldtransactionnumber is null
			--FCIS_14.6.0.0$HSBCHK :: Amanullakhan :: Maker and Checker Date Time changes  :: :: 24-Jan-2023 :: Start
            --Changing from Maker_dt_stamp to txn_auth_time as txn_auth_time will have app date and maker_dt_stamp will have server date
			--AND  to_date(b.Maker_Dt_STAMP) = pkgDatetoday  --HSBC UPGRADE
			AND  to_date(b.TXN_AUTH_TIME) = pkgDatetoday
			--FCIS_14.6.0.0$HSBCHK :: Amanullakhan :: Maker and Checker Date Time changes  :: :: 24-Jan-2023 :: Ends
			AND  B.TRANSACTIONTYPE = iptxntype
			--Sandip@HSBC 2850 QC-6311 including both the tables
			--FCIS_12.1.0.0.0$HSBCHK_R1 :: ITR1 :: #294 :: Jaspreet Singh :: 10-SEP-2016 :: starts
			AND B.Auth_Stat='A'
			--FCIS_12.1.0.0.0$HSBCHK_R1 :: ITR1 :: #294 :: Jaspreet Singh :: 10-SEP-2016 :: ends
			AND  B.TRANSACTIONNUMBER NOT IN
				(SELECT transactionnumber FROM
					(
					 SELECT	transactionnumber	,transactionmode,txn_save_time,amountapplied,unitsapplied,
					 fundid,RANK() OVER (ORDER BY nvl(txn_save_time,Maker_Dt_STAMP) ASC,transactionnumber ASC) savetime_rank
					 FROM
								(
									SELECT	transactionnumber	,transactionmode,txn_save_time,amountapplied,unitsapplied,fundid,Maker_Dt_STAMP
									FROM	CONSOLIDATEDTXNTBL where unitholderid = ipUHId
									AND FUNDID = ipFundid
									AND Transactiontype = iptxntype
									AND oldtransactionnumber is NULL
									--FCIS_12.1.0.0.0$HSBCHK_R1 :: ITR1 :: #294 :: Jaspreet Singh :: 10-SEP-2016 :: starts
									AND Auth_Stat='A'
									--FCIS_12.1.0.0.0$HSBCHK_R1 :: ITR1 :: #294 :: Jaspreet Singh :: 10-SEP-2016 :: ends
									/*UNION
									SELECT	transactionnumber	,transactionmode,txn_save_time,amountapplied,unitsapplied,fundid,Maker_Dt_STAMP
									FROM	UNAUTHCONSOLIDATEDTXNTBL where unitholderid = ipUHId
									AND FUNDID = ipFundid
									AND Transactiontype = iptxntype
									AND oldtransactionnumber is NULL*/  --COMMENT As part of HSBC Upgrade No UNAUTHCONSOLIDATEDTXNTBL
								)  X
					 ) d1
				     WHERE d1.savetime_rank=1
				 )
			Group by TransactionNumber ;
			/*UNION
			SELECT  TransactionNumber,SUM(DECODE(TRANSACTIONMODE,'A',
			--Sandip@HSBC 2850/6600-start
			--B.amountapplied,
						NVL(B.amountapplied,
						(
						 Select STRING_VALUE from
						 TABLE(STR.split_pipe(
						 sfGetExchAmount
						 (
						 B.TransactionCurrency
						,c.Fundbasecurrency
						,B.Transactioncurrencyamount
						,NULL
						,C.Fundid
						,NULL
						 ),'~'))
			            where Rownum<= 1)
						)--NVL
			--Sandip@HSBC 2850/6600-End
			,B.unitsapplied * A.declarednav)) AS ttxnamt
			FROM   FUNDPRICEHDRTBL A,UNAUTHCONSOLIDATEDTXNTBL B ,Funddemographicstbl c
			WHERE   A.fundid = B.fundid AND  b.unitholderid = ipUHId
			AND A.FUNDID=NVL(ipFundid,A.FUNDID)   AND	a.latestprice <> 0
			--Sandip@HSBC 2850/6600-start
			AND  C.Fundid=NVL(ipFundid,A.FUNDID)
			AND  C.LatestRule<>0
			AND  C.Auth_Stat='A'
			--Sandip@HSBC 2850/6600-End
			AND a.Auth_Stat = 'A' AND	b.oldtransactionnumber IS NULL
			AND	b.Maker_Dt_STAMP = pkgDatetoday AND	B.transactiontype = iptxntype
			--Sandip@HSBC 2850 QC-6311 Client is not looking for ranking here
			AND B.TRANSACTIONNUMBER NOT IN
				(SELECT transactionnumber FROM
					(
					SELECT	transactionnumber	,transactionmode,txn_save_time,amountapplied,unitsapplied,
					fundid,RANK() OVER (ORDER BY nvl(txn_save_time,Maker_Dt_STAMP) ASC,transactionnumber ASC) savetime_rank
					FROM (
										SELECT	transactionnumber	,transactionmode,txn_save_time,amountapplied,unitsapplied,fundid,Maker_Dt_STAMP
										FROM	CONSOLIDATEDTXNTBL where unitholderid = ipUHId
										AND FUNDID = ipFundid
										AND Transactiontype = iptxntype
										AND oldtransactionnumber is NULL
										UNION
										SELECT	transactionnumber	,transactionmode,txn_save_time,amountapplied,unitsapplied,fundid,Maker_Dt_STAMP
										FROM	UNAUTHCONSOLIDATEDTXNTBL where unitholderid = ipUHId
										AND FUNDID = ipFundid
										AND Transactiontype = iptxntype
										AND oldtransactionnumber is NULL
						        )  X

					) d1
				    WHERE d1.savetime_rank=1
				 )
			Group by TransactionNumber; */   	--COMMENT As part of HSBC Upgrade No UNAUTHCONSOLIDATEDTXNTBL

    -- Cursor to fetch redemption transaction with link subscription
    CURSOR c_RedLinkSub(
    		ipUHID 		VARCHAR2
    		,ipperiod	NUMBER
    		) IS
     	SELECT	DISTINCT A.transactionnumber , b.DealingDate
      	FROM 	AGEINGHIERARCHYTBL a , Consolidatedtxntbl b
      	WHERE	--linktxndate > (transactiondate - ipperiod) AND
		b.unitholderid = ipUHID
		--FCIS_14.6.0.0$HSBCHK :: Amanullakhan :: Maker and Checker Date Time changes  :: :: 24-Jan-2023 :: Start
        --Changing from Maker_dt_stamp to txn_auth_time as txn_auth_time will have app date and maker_dt_stamp will have server date 
		--AND to_date(b.Maker_Dt_STAMP)=pkgDatetoday    --HSBC UPGRADE
		AND to_date(b.TXN_AUTH_TIME)=pkgDatetoday
		--FCIS_14.6.0.0$HSBCHK :: Amanullakhan :: Maker and Checker Date Time changes  :: :: 24-Jan-2023 :: Ends
		AND a.TransactionNumber= b.TransactionNumber
		AND a.Transactionnumber like '03%'
		AND a.Transactionnumber <> a.linktxnnumber
		--FCIS_12.1.0.0.0$HSBCHK_R1 :: ITR1 :: #294 :: Jaspreet Singh :: 10-SEP-2016 :: starts
		AND b.Auth_Stat='A'
		--FCIS_12.1.0.0.0$HSBCHK_R1 :: ITR1 :: #294 :: Jaspreet Singh :: 10-SEP-2016 :: ends
		--Sandip@HSBC 2850/qc 6462-start
		AND b.OldTransactionNumber IS NULL ;
		--Sandip@HSBC 2850/qc 6462-End

     CURSOR  C_LINKEDSUBDEALDATE( ipTransactionNumber  Consolidatedtxntbl.TransactionNumber%Type
                                              ,ipUHID   Unitholdertbl.Unitholderid%Type
                                              ,ipperiod Number
                                              ,IpDealingDate  Consolidatedtxntbl.DealingDate%Type
                                              ) IS

		SELECT K.TransactionNumber,
		J.Linktxnnumber ,
		K.Dealingdate ,
		--J.Dealingdate,
		K.Maker_Dt_STAMP ,
		--Sandip@HSBC 2850/QC6591 -start
		K.Unitholderid
		--Sandip@HSBC 2850/QC6591-end
		FROM Consolidatedtxntbl K,
		(SELECT A.Linktxnnumber, A.Transactionnumber,A.Fundid, A.unitholderid,A.Dealingdate   FROM
									Ageinghierarchytbl A
									WHERE  A.TransactionNumber=ipTransactionNumber
									AND A.unitholderid=ipUHID
									) J
		WHERE (K.TRANSACTIONNUMBER=J.Linktxnnumber OR K.Transactionnumber=J.Transactionnumber)
		AND K.DealingDate BETWEEN  (IpDealingDate-ipperiod)  AND IpDealingDate
		--Sandip@HSBC 2850/QC6591
		AND ((SUBSTR(K.TransactionNumber,1,2)IN ('02','05') AND tcountInsert=0 AND ROWNUM <=1 ) OR (tcountInsert=1))
		--FCIS_12.1.0.0.0$HSBCHK_R1 :: ITR1 :: #294 :: Jaspreet Singh :: 10-SEP-2016 :: starts
		AND K.Auth_Stat='A'
		--FCIS_12.1.0.0.0$HSBCHK_R1 :: ITR1 :: #294 :: Jaspreet Singh :: 10-SEP-2016 :: ends
		;
        --Sandip@HSBC 2850/QC6591

    --Cursor to fetch records for Redemption on loss
    CURSOR c_redLoss(
    		ipUHID VARCHAR2
    		) IS
     	SELECT	DISTINCT a.transactionnumber
      	FROM 	AGEINGHIERARCHYTBL a
      	,Consolidatedtxntbl  b
      	WHERE 	a.unitholderid= ipUHID
      			AND a.Transactionnumber like '03%'
      			AND	a.Transactionnumber <> linktxnnumber
      			--Sandip@HSBC 2850/QC-6405
      			AND b.Oldtransactionnumber Is Null
      			AND a.TransactionNumber=b.TransactionNumber
				--FCIS_14.6.0.0$HSBCHK :: Amanullakhan :: Maker and Checker Date Time changes  :: :: 24-Jan-2023 :: Start
                --Changing from Maker_dt_stamp to txn_auth_time as txn_auth_time will have app date and maker_dt_stamp will have server date
      			--AND to_date(b.Maker_Dt_STAMP)=pkgDatetoday
				AND to_date(b.TXN_AUTH_TIME)=pkgDatetoday
				--FCIS_14.6.0.0$HSBCHK :: Amanullakhan :: Maker and Checker Date Time changes  :: :: 24-Jan-2023 :: Ends
				--FCIS_12.1.0.0.0$HSBCHK_R1 :: ITR1 :: #294 :: Jaspreet Singh :: 10-SEP-2016 :: starts
				AND b.Auth_Stat='A'
				--FCIS_12.1.0.0.0$HSBCHK_R1 :: ITR1 :: #294 :: Jaspreet Singh :: 10-SEP-2016 :: ends
				;  --HSBC UPGRADE
      			--Sandip@HSBC 2850/QC-6405

    -- Cursor to fetch the transactions done after UH Info change
    CURSOR c_uhinfochange(
    		ipUHID 		VARCHAR2
    		,ipperiod	NUMBER
    		) IS
    	SELECT	* FROM UNITHOLDERTBL  U1
      	WHERE 	unitholderid = ipUHID
      	AND	Maker_Dt_STAMP BETWEEN (pkgDatetoday - ipperiod) AND pkgDatetoday
      	AND EXISTS (SELECT 1 FROM UNITHOLDERHISTORYTBL U2 WHERE U2.UNITHOLDERID=U1.UNITHOLDERID);

		-- Cursor to fecth the transactions done in a given period
		CURSOR C_TradeVolFund(ipUHID  VARCHAR2 ) IS
		Select Distinct Fundid From Consolidatedtxntbl
		Where 
		--FCIS_14.6.0.0$HSBCHK :: Amanullakhan :: Maker and Checker Date Time changes  :: :: 24-Jan-2023 :: Start
        --Changing from Maker_dt_stamp to txn_auth_time as txn_auth_time will have app date and maker_dt_stamp will have server date 
		--to_date(Maker_Dt_STAMP)=pkgDatetoday
		to_date(TXN_AUTH_TIME)=pkgDatetoday
		--FCIS_14.6.0.0$HSBCHK :: Amanullakhan :: Maker and Checker Date Time changes  :: :: 24-Jan-2023 :: Ends
		AND Unitholderid=ipUHID
		And Oldtransactionnumber Is Null
		--FCIS_12.1.0.0.0$HSBCHK_R1 :: ITR1 :: #294 :: Jaspreet Singh :: 10-SEP-2016 :: starts
		AND Auth_Stat='A'
		--FCIS_12.1.0.0.0$HSBCHK_R1 :: ITR1 :: #294 :: Jaspreet Singh :: 10-SEP-2016 :: ends
		;
		/*UNION
		Select Distinct Fundid From UnauthConsolidatedtxntbl
		Where MakerDate=pkgDatetoday
		And	Oldtransactionnumber Is Null
		AND Unitholderid=ipUHID;*/ --COMMENT As part of HSBC Upgrade No UNAUTHCONSOLIDATEDTXNTBL

        CURSOR c_TradeVol(
		ipUHID 		VARCHAR2
		,ipperiod 	NUMBER
		,ipFundid    VARCHAR2
		--Sandip@HSBC/QC6601 as from price date should be based on Application date and Period criteria
		,IpDatestring VARCHAR2
		--Sandip@HSBC/QC6601
		) IS
		Select	Frompricedate,Transactionnumber,Fundid
		--Sandip@HSBC/6810/3106
		,Maker_Dt_STAMP
		--Sandip@HSBC/6810/3106
		From 	Consolidatedtxntbl C1
		Where	Unitholderid =ipUHID
		And     Fundid=ipFundid
		And	Oldtransactionnumber Is Null
		--FCIS_12.1.0.0.0$HSBCHK_R1 :: ITR1 :: #294 :: Jaspreet Singh :: 10-SEP-2016 :: starts
		AND C1.Auth_Stat='A'
		--FCIS_12.1.0.0.0$HSBCHK_R1 :: ITR1 :: #294 :: Jaspreet Singh :: 10-SEP-2016 :: ends
		--Sandip@HSBC/QC6601
		AND Frompricedate IN (SELECT TO_DATE(STRING_VALUE) FROM TABLE (STR.split_pipe(IpDatestring,'~')));
		--Sandip@HSBC/QC6601
		---And Maker_Dt_STAMP=Pkgdatetoday
		/*And Frompricedate In (Select A1.Frompricedate From
										(
										 Select F1.Frompricedate,F1.Fundid,F1.Unitholderid,
										 Rank() Over (Partition By F1.Unitholderid,F1.Fundid Order By F1.Txn_Save_Time Desc) Savetime_Rank
										    FROM    (
												Select Frompricedate,Fundid,Unitholderid,Txn_Save_Time
												From Consolidatedtxntbl  Where
												Unitholderid=ipUHID
												And Fundid=ipFundid
												--And Maker_Dt_STAMP=Pkgdatetoday
												And Frompricedate  <= Pkgdatetoday
												--Sandip@HSBC/UAT/2850/6601
												UNION ALL
												Select Frompricedate,Fundid,Unitholderid,Txn_Save_Time
												From UnauthConsolidatedtxntbl  Where
												Unitholderid=ipUHID
												And Fundid=ipFundid
												--And Maker_Dt_STAMP=Pkgdatetoday
												And Frompricedate  <= Pkgdatetoday
												)  F1
										   ) A1
												Where  A1.Fundid=ipFundid

												And A1.Savetime_Rank<= ipperiod
												--Sandip@HSBC/UAT/2850/6601
										)*/

		/*Union
		Select	Frompricedate,Transactionnumber,Fundid
		--Sandip@HSBC/6810/3106
		,Maker_Dt_STAMP
		--Sandip@HSBC/6810/3106
		From 	Unauthconsolidatedtxntbl C1
		Where	Unitholderid = ipUHID
		And     Fundid=ipFundid
		And	Oldtransactionnumber Is Null
		--And Maker_Dt_STAMP=Pkgdatetoday
		--Sandip@HSBC/QC6601
		AND Frompricedate IN (SELECT TO_DATE(STRING_VALUE) FROM TABLE (STR.split_pipe(IpDatestring,'~'))); */ --COMMENT As part of HSBC Upgrade No UNAUTHCONSOLIDATEDTXNTBL
		--Sandip@HSBC/QC6601
		--AND Frompricedate IN (
		/*And Frompricedate In (Select A1.Frompricedate From
										(
										 Select F1.Frompricedate,F1.Fundid,F1.Unitholderid,
										 Rank() Over (Partition By F1.Unitholderid,F1.Fundid Order By F1.Txn_Save_Time Desc) Savetime_Rank
										      FROM  (
												Select Frompricedate,Fundid,Unitholderid,Txn_Save_Time
												From Consolidatedtxntbl  Where
												Unitholderid=ipUHID
												And Fundid=ipFundid
												--And Maker_Dt_STAMP=Pkgdatetoday
												And Frompricedate  <= Pkgdatetoday
												--Sandip@HSBC/UAT/2850/6601
												UNION ALL
												Select Frompricedate,Fundid,Unitholderid,Txn_Save_Time
												From UnauthConsolidatedtxntbl  Where
												Unitholderid=ipUHID
												And Fundid=ipFundid
												--And Maker_Dt_STAMP=Pkgdatetoday
												And Frompricedate  <= Pkgdatetoday
												)  F1
										   ) A1
												Where  A1.Fundid=ipFundid
												--Sandip@HSBC/UAT/2850/6601
												And A1.Savetime_Rank<= ipperiod
												--Sandip@HSBC/UAT/2850/6601
							             );*/

    -- Cursor to fecth the Transactions based on Dealing Date.
    CURSOR c_TxnsDealingDate(
    		ipUHID 		VARCHAR2
    		,ipperiod 	NUMBER
    		) IS
    	SELECT	Maker_Dt_STAMP,transactionnumber
      	FROM 	CONSOLIDATEDTXNTBL
      	WHERE	unitholderid = ipUHID
      			AND	oldtransactionnumber IS NULL
      			AND	(DealingDate BETWEEN (pkgDatetoday - ipperiod) AND pkgDatetoday)
				--FCIS_14.6.0.0$HSBCHK :: Amanullakhan :: Maker and Checker Date Time changes  :: :: 24-Jan-2023 :: Start
                --Changing from Maker_dt_stamp to txn_auth_time as txn_auth_time will have app date and maker_dt_stamp will have server date 
      			--AND Maker_Dt_STAMP=pkgDatetoday
				AND TXN_AUTH_TIME=pkgDatetoday
				--FCIS_14.6.0.0$HSBCHK :: Amanullakhan :: Maker and Checker Date Time changes  :: :: 24-Jan-2023 :: Ends
				--FCIS_12.1.0.0.0$HSBCHK_R1 :: ITR1 :: #294 :: Jaspreet Singh :: 10-SEP-2016 :: starts
				AND Auth_Stat='A'
				;
				--FCIS_12.1.0.0.0$HSBCHK_R1 :: ITR1 :: #294 :: Jaspreet Singh :: 10-SEP-2016 :: ends;

    --Sandip@HSBC6.5 /2850
    --Here transaction to be picked up based on dealing date only imidiate previous tranaction if there is no subsequent subscription transaction with in period
           CURSOR  C_DEALINGDATESUBS(ipUHID              Unitholdertbl.Unitholderid%Type) IS
           --Sandip@HSBC6.5 /2850 /6421
           SELECT a.Fundid, a.DealingDate AS DealingDate, ipUHID AS UHID FROM
           --SELECT a.Fundid, Max(a.DealingDate) AS DealingDate, ipUHID AS UHID FROM
           --Sandip@HSBC6.5 /2850 /6421
	       (
					SELECT Fundid , DealingDate FROM consolidatedtxntbl
					WHERE 
					--FCIS_14.6.0.0$HSBCHK :: Amanullakhan :: Maker and Checker Date Time changes  :: :: 24-Jan-2023 :: Start
                    --Changing from Maker_dt_stamp to txn_auth_time as txn_auth_time will have app date and maker_dt_stamp will have server date
					--to_date(Maker_Dt_STAMP)=pkgDatetoday
					to_date(TXN_AUTH_TIME)=pkgDatetoday
					--FCIS_14.6.0.0$HSBCHK :: Amanullakhan :: Maker and Checker Date Time changes  :: :: 24-Jan-2023 :: Ends
					AND Transactiontype='02'
					AND Unitholderid=ipUHID
					AND OLDTransactionNumber IS NULL
					--FCIS_12.1.0.0.0$HSBCHK_R1 :: ITR1 :: #294 :: Jaspreet Singh :: 10-SEP-2016 :: starts
					AND Auth_Stat='A'
					--FCIS_12.1.0.0.0$HSBCHK_R1 :: ITR1 :: #294 :: Jaspreet Singh :: 10-SEP-2016 :: ends
					/*UNION
					SELECT Fundid , DealingDate   FROM Unauthconsolidatedtxntbl WHERE
					Maker_Dt_STAMP=pkgDatetoday
					AND Transactiontype='02'
					AND OLDTransactionNumber IS NULL
					AND Unitholderid=ipUHID  */ --COMMENT As part of HSBC Upgrade No UNAUTHCONSOLIDATEDTXNTBL
	       ) a  ;
	        --Sandip@HSBC6.5 /2850 /6421
           --GROUP BY Fundid;
            --Sandip@HSBC6.5 /2850 /6421


	CURSOR C_SUBTRANSPERIOD( ipUHID              Unitholdertbl.Unitholderid%Type
	                                                  ,ipFundid           Consolidatedtxntbl.Fundid%Type
	                                                  ,ipDealingDate   Consolidatedtxntbl.DealingDate%Type
	                                                  ,ipperiod            Number
	                                  ) IS
		SELECT  X.TransactionNumber, X.unitholderid ,X.Fundid ,X.DealingDate,X.Maker_Dt_STAMP,X.SaveRank
		FROM  (
		              SELECT  b.TransactionNumber ,b.Maker_Dt_STAMP ,b.DealingDate , b.Unitholderid ,b.FUNDID ,RANK() OVER( PARTITION BY b.Unitholderid, b.Fundid ORDER BY   TransactionNumber desc ) AS SAVERANK --Sandip@HSBC/UAT/3106 Desc is added
		              FROM (
										   SELECT C.Unitholderid,C.TransactionNumber,C.DealingDate,c.Maker_Dt_STAMP,C.FUNDID
										   --Sandip@HSBC/UAT/3106/QC6810
										   ,C.Transactiontype
										   --Sandip@HSBC/UAT/3106/QC6810
										   FROM Consolidatedtxntbl C,
														  (
														  SELECT Unitholderid, FUNDID ,COUNT(1)
														  FROM (SELECT Unitholderid,FUNDID FROM Consolidatedtxntbl
																WHERE Unitholderid =ipUHID
																AND FUNDID=ipFundid
																AND DealingDate BETWEEN ipDealingDate-ipperiod AND ipDealingDate
																AND Transactiontype='02'
																--FCIS_12.1.0.0.0$HSBCHK_R1 :: ITR1 :: #294 :: Jaspreet Singh :: 10-SEP-2016 :: starts
																AND Auth_Stat='A'
																--FCIS_12.1.0.0.0$HSBCHK_R1 :: ITR1 :: #294 :: Jaspreet Singh :: 10-SEP-2016 :: ends
																		/*UNION ALL
																		SELECT Unitholderid,FUNDID FROM UnauthConsolidatedtxntbl
																		WHERE Unitholderid =ipUHID
																		AND FUNDID=ipFundid
																		AND DealingDate BETWEEN ipDealingDate-ipperiod AND ipDealingDate
																		AND Transactiontype='02' */ --COMMENT As part of HSBC Upgrade No UNAUTHCONSOLIDATEDTXNTBL
																	 ) Y
														  GROUP BY Unitholderid, FUNDID
														  HAVING COUNT(1) > 1
														  )  J
										  WHERE C.Unitholderid =ipUHID
										  AND C.FUNDID=ipFundid
										  AND J.Fundid= C.FUNDID
										  AND C.OLDTransactionNumber IS NULL
										  AND J.Unitholderid= C.Unitholderid
										  AND DealingDate BETWEEN ipDealingDate-ipperiod AND ipDealingDate
										  --Sandip@HSBC/UAT/3106/QC6810
										  AND C.Transactiontype='02'
										  --Sandip@HSBC/UAT/3106/QC6810
										  --FCIS_12.1.0.0.0$HSBCHK_R1 :: ITR1 :: #294 :: Jaspreet Singh :: 10-SEP-2016 :: starts
											AND C.Auth_Stat='A'
										--FCIS_12.1.0.0.0$HSBCHK_R1 :: ITR1 :: #294 :: Jaspreet Singh :: 10-SEP-2016 :: ends
										 /* UNION
										  SELECT A.Unitholderid,A.TransactionNumber,A.DealingDate,A.Maker_Dt_STAMP,A.FUNDID
										  --Sandip@HSBC/UAT/3106/QC6810
										  ,A.Transactiontype
										  --Sandip@HSBC/UAT/3106/QC6810
										  FROM  UnauthConsolidatedtxntbl  A,
												(
													SELECT Unitholderid, FUNDID ,COUNT(1)
													FROM
															  (
																SELECT Unitholderid,FUNDID FROM Consolidatedtxntbl
																WHERE Unitholderid =ipUHID
																AND FUNDID=ipFundid
																AND DealingDate BETWEEN ipDealingDate-ipperiod AND ipDealingDate
																AND Transactiontype='02'
																UNION ALL
																SELECT Unitholderid,FUNDID FROM UnauthConsolidatedtxntbl
																WHERE Unitholderid =ipUHID
																AND FUNDID=ipFundid
																AND DealingDate BETWEEN ipDealingDate-ipperiod AND ipDealingDate
																AND Transactiontype='02'
															  ) Y
													GROUP BY Unitholderid, FUNDID
													HAVING COUNT(1) > 1
													)  K
										WHERE A.Unitholderid =ipUHID
										AND A.FUNDID=ipFundid
										AND K.Fundid= A.FUNDID
										AND A.OLDTransactionNumber IS NULL
										AND K.Unitholderid= A.Unitholderid
										AND DealingDate BETWEEN ipDealingDate-ipperiod AND ipDealingDate
										--Sandip@HSBC/UAT/3106/QC6810
										AND A.Transactiontype='02'
										--Sandip@HSBC/UAT/3106/QC6810 */--COMMENT As part of HSBC Upgrade No UNAUTHCONSOLIDATEDTXNTBL

		              ) b
		)  X
WHERE X.SaveRank < 3;
		--Sandip@HSBC6.5 /2850
--<HSBC J2EE Upgrade Debug Proc Added Sujith.M.G 01/FEB/2016 Starts>--
PROCEDURE Dbg(p_msg VARCHAR2) IS
	l_Msg VARCHAR2(32767);
BEGIN
	l_Msg := 'SPGTAPINVTXNMONITOR_CUSTOM ==> '||p_Msg;
	Debug.Pr_Debug('UT' ,l_Msg);
END Dbg;
--<HSBC J2EE Upgrade Debug Proc Added Sujith.M.G 01/FEB/2016 Ends>--

Function sfgetPriceDate(ipFundId  In Funddemographicstbl.fundid%type,
                        PriceDate Out Date) return boolean IS
BEGIN
  Dbg('ipFundId----' || ipFundId);
  select A.EFFECTIVEDATE
    INTO PriceDate
    from FUNDPRICEHDRTBL a
   where a.fundid = ipFundId
     and a.ONCE_AUTH = 'Y'
	 and a.RECORD_Stat = 'O'  --HSBC Upgrade
     AND A.LATESTPRICE <> 0;
  Dbg('PriceDate----' || PriceDate);
  return true;
EXCEPTION
  WHEN OTHERS THEN
    return false;
END;
--IFS-ORA692 :: FCIS 6.5.0.0.0$HSBCHK_R43 :: Usha :: 2-Dec-2013:: end
 	--Procedure to insert the records based on the criterion
	PROCEDURE spInsertData(
           ipUHId              		VARCHAR2
           ,iptxntype           	VARCHAR2
           ,ipcriteria          	VARCHAR2
           ,ipinvestortype      	VARCHAR2
           ,ipperiod            	NUMBER
           ,iptransactionnumber 	VARCHAR2
           ,ipMaker_Dt_STAMP		DATE
           ) IS
	BEGIN
    	Dbg('inside SPINSERTDATA ipinvestortype'||ipinvestortype);
		Dbg('inside SPINSERTDATA ipUHId'||ipUHId);
		Dbg('inside SPINSERTDATA iptxntype'||iptxntype);
		Dbg('inside SPINSERTDATA ipcriteria'||ipcriteria);
		Dbg('inside SPINSERTDATA ipperiod'||ipperiod);
		Dbg('inside SPINSERTDATA ipMaker_Dt_STAMP'||ipMaker_Dt_STAMP);
		Dbg('inside SPINSERTDATA iptransactionnumber'||iptransactionnumber);
        INSERT INTO GTAPINVTXNMONITORTBL_CUSTOM
        (SELECT  DISTINCT	a.CIFNumber
        					,a.UnitholderID
        					,b.FundId
        					,c.FundName
        					,b.TransactionType
        					,b.TransactionDate
        					,b.Dealingdate
        					,b.Transactionnumber
        					,c.Fundbasecurrency
        					,b.Transactionmode
        					,decode(transactionmode,'A',b.Transactioncurrencyamount,b.settlementamtintxnccy)
        					,decode(transactionmode,'A',b.Amountapplied,b.settlementamtinfbccy)
        					,round(rtrim(rtrim(SFGETEXCHAMOUNT_CUSTOM(
        											c.fundbasecurrency
                                                  	,'USD'
                                                  	,decode(transactionmode,'A',b.Amountapplied,b.settlementamtinfbccy)
                                                  	,''
                                                  	,b.fundid
                                                 	,''
                                                 	),'0123456789.0123456789'),'~'),6)
                            ,b.Maker_ID
                            ,b.Checker_ID
                            ,d.Transactionfrequency
                            ,b.allotedflag
                            ,b.ModuleId
                            ,b.Unitsapplied
                            ,c.AmcId
                            ,c.fundFamily
                            ,ipcriteria
                            ,ipinvestortype
                            ,b.TransactionCurrency
                            ,b.reftype
                            ,b.Maker_Dt_STAMP
                           	,a.firstname
                           	,sysdate
          FROM	UNITHOLDERTBL a
          		,CONSOLIDATEDTXNTBL b
          		,FUNDDEMOGRAPHICSTBL c
          		,TXNPROCESSINGRULESTBL d
          WHERE	a.UnitholderId = b.Unitholderid
          		AND	b.unitholderid = ipUHId
          		AND 	a.RECORD_STAT = 'O' --HSBC UPGRADE
          		AND 	a.CifNumber = b.Cifnumber
          		AND	b.Fundid=c.Fundid
          		AND	b.fundid = d.Fundid
          		AND	b.Transactiontype= NVL(iptxntype, B.Transactiontype)
          		AND	b.Transactionnumber = NVL(iptransactionnumber, b.Transactionnumber)
          		AND	b.oldtransactionnumber is null
          		AND	c.Fundid = d.Fundid
				AND	c.RECORD_STAT = a.RECORD_STAT --Hsbc UPGRADE
          		AND	c.Latestrule <> 0
				--FCIS_12.1.0.0.0$HSBCHK_R1 :: ITR1 :: #294 :: Jaspreet Singh :: 10-SEP-2016 :: starts
				AND b.Auth_Stat='A'
				--FCIS_12.1.0.0.0$HSBCHK_R1 :: ITR1 :: #294 :: Jaspreet Singh :: 10-SEP-2016 :: ends
          		AND	c.Ruleeffectivedate = d.Ruleeffectivedate
				AND	b.Transactiontype =	d.Transactiontype 	--Hsbc UPGRADE
          		--AND	d.authType = 'A'  --Hsbc UPGRADE
          		AND	(to_Date(trunc(b.Maker_Dt_STAMP)) between(trunc(ipMaker_Dt_STAMP) - NVL(ipperiod,0)) AND trunc(ipMaker_Dt_STAMP))
          		--AND	(b.makerdate between(ipMakerDate - NVL(ipperiod,0)) AND ipMakerDate)  --Hsbc UPGRADE
          		--AND	( DECODE(ipDateType,'D',b.DealingDate,b.MakerDate) between(ipMakerDate - NVL(ipperiod,0)) AND ipMakerDate)
          		AND	b.transactionnumber Not in
	        				(Select	Transactionnumber
	        				from 	GTAPINVTXNMONITORTBL_CUSTOM
                			where 	investortype = ipinvestortype
                			AND  	txnextractcriteria=ipcriteria
                			AND transactionnumber = NVL(iptransactionnumber, b.Transactionnumber)
                			UNION
							select	Transactionnumber
	        				from 	GTAPINVTXNMONITORTBL_P_CUSTOM
                			where 	investortype = ipinvestortype
                			AND  	txnextractcriteria=ipcriteria
                					AND transactionnumber = NVL(iptransactionnumber, b.Transactionnumber))
         /* UNION  --COMMENT As part of HSBC Upgrade No UNAUTHCONSOLIDATEDTXNTBL
          SELECT  DISTINCT	a.CIFNumber
          					,a.UnitholderID
          					,b.FundId
          					,c.FundName
          					,b.TransactionType
          					,b.TransactionDate
          					,b.Dealingdate
          					,b.Transactionnumber
          					,c.Fundbasecurrency
          					,b.Transactionmode
        					,b.Transactioncurrencyamount
        					,b.Amountapplied
        					,round(rtrim(rtrim(sfGetExchAmount(
        											c.fundbasecurrency
                                                  	,'USD'
                                                  	,b.Amountapplied
                                                  	,''
                                                  	,b.fundid
                                                 	,''
                                                 	),'0123456789.0123456789'),'~'),6)
                           	,b.Maker_ID
                           	,b.Checker_ID
                           	,d.Transactionfrequency
                           	,'N'
                           	,b.ModuleId
                           	,b.Unitsapplied
                           	,c.AmcId
                           	,c.fundFamily
                           	,ipcriteria
                           	,ipinvestortype
                           	,b.TransactionCurrency
                           	,b.reftype
                           	,b.Maker_Dt_STAMP
                           	,a.firstname
                           	,sysdate
	        FROM 	UNITHOLDERTBL a
	        		,UNAUTHCONSOLIDATEDTXNTBL b
	        		,FUNDDEMOGRAPHICSTBL c
	        		,TXNPROCESSINGRULESTBL d
	        		--Vipul@Hsbc PROD/3763 On 26-Mar-2012 Start
	        		--, UNITHOLDERADDINFOTBL e
	        		--Vipul@Hsbc PROD/3763 On 26-Mar-2012 End
	        WHERE 	a.UnitholderId = b.Unitholderid
	        		AND	b.unitholderid = ipUHId
	        		AND	a.AuthRejectStatus = 'A'
	        		AND	a.CifNumber = b.Cifnumber
				    AND	b.Fundid=c.Fundid
			        AND	b.fundid = d.Fundid
				    AND	b.Transactiontype =  NVL(iptxntype, B.Transactiontype)
	        		AND	b.Transactionnumber = NVL(iptransactionnumber, b.Transactionnumber)
	        		AND	b.oldtransactionnumber is null
	        		AND	c.Fundid = d.Fundid
	        		AND	c.Authtype = 'A'
	        		AND	c.Latestrule <>0
	        		AND	c.Ruleeffectivedate = d.Ruleeffectivedate
	        		AND	d.authType = 'A'
	        		--Sandip@HSBC/UAT/3106
	        		--AND	(b.Maker_Dt_STAMP between(pkgDatetoday - NVL(ipperiod,0)) AND pkgDatetoday)
	        		AND	(b.Maker_Dt_STAMP between(ipMaker_Dt_STAMP - NVL(ipperiod,0)) AND ipMaker_Dt_STAMP)
					--AND	( DECODE(ipDateType,'D',b.DealingDate,b.Maker_Dt_STAMP) between(ipMaker_Dt_STAMP - NVL(ipperiod,0)) AND ipMaker_Dt_STAMP)
					--Sandip@HSBC/UAT/3106
					AND	b.transactionnumber not in
	        				(select	Transactionnumber
	        				from 	GTAPINVTXNMONITORTBL_CUSTOM
                			where 	investortype = ipinvestortype
                			AND  	txnextractcriteria=ipcriteria
                					AND transactionnumber = NVL(iptransactionnumber, b.Transactionnumber)
                			UNION
							select	Transactionnumber
	        				from 	GTAPINVTXNMONITORTBL_CUSTOM
                			where 	investortype = ipinvestortype
                			AND  	txnextractcriteria=ipcriteria
                					AND transactionnumber = NVL(iptransactionnumber, b.Transactionnumber)
                					)*/
                	);
		COMMIT;
		Dbg('after commit'||SQL%ROWCOUNT);

	EXCEPTION
	    WHEN NO_DATA_FOUND THEN
		        --Sandip@HSBC 6.5/2850-6594-start
		        pkgKeyString:=pkgKeyString||iptransactionnumber;
				Dbg('Inside No data found and skip'||iptransactionnumber);
				pkgError.ErrorCode:='I-FAIL';
				pkgError.Description:=SUBSTR(SQLERRM,1,150);
				pkgError.ProcedureName:='SPGTAPINVTXNMONITOR_CUSTOM';
				spinsertresulttbl(pkgError.ErrorCode ,'GTAPINVTXNMONITORTBL_CUSTOM',pkgError.Description,pkgError.ProcedureName,pkgKeyString,pkgError.ErrorNumber);
				--Sandip@HSBC 6.5/2850-6594-End
		WHEN OTHERS THEN
		        --Sandip@HSBC 6.5/2850-6594-start
				pkgError.ErrorCode:='I-FAIL';
				pkgKeyString:=pkgKeyString||iptransactionnumber;
				pkgError.Description:=SUBSTR(SQLERRM,1,150);
				pkgError.ProcedureName:='SPGTAPINVTXNMONITOR_CUSTOM';
				Dbg(' Records to insert data not Found: '||SUBSTR(SQLERRM,1,150)||iptransactionnumber);
				spinsertresulttbl(pkgError.ErrorCode ,'GTAPINVTXNMONITORTBL_CUSTOM',pkgError.Description,pkgError.ProcedureName,pkgKeyString,pkgError.ErrorNumber);
				--Sandip@HSBC 6.5/2850-6594-End
	END spInsertData;

	BEGIN

		Dbg('inside SPGTAPINVTXNMONITOR_CUSTOM');

		SELECT	datetoday INTO	pkgDatetoday
		FROM	SYSPARAMTBL;

		Dbg('ipCalledFrom'||ipCalledFrom);

		--Sandip@HSBC UAT/3106
		IF NVL(ipCalledFrom,'~')='B' THEN
			spFmgGetPrevWorkDate(pkgDatetoday
						,1
						,PkgPreviousDate
						,pkgError.ErrorCode
						,pkgError.Description
						,PkModuleid
						);
		    Dbg(pkgError.ErrorCode||'pkgError.ErrorCode');
			IF pkgError.ErrorCode ='I-SUCCESS' THEN
				pkgDatetoday:=PkgPreviousDate;
			END IF ;
		End if;
		--Sandip@HSBC UAT/3106

		--Sandip@HSBC 6.5/2850-6594-start
	 	pkgKeyString:= TO_CHAR(SYSDATE,'DDMMYYYYMMHHSS');
	 	--Sandip@HSBC 6.5/2850-6594-End
	 	Dbg('pkgDatetoday' ||pkgDatetoday );
	 	-- Inserting the records into purge table
  		INSERT INTO GTAPINVTXNMONITORTBL_P_CUSTOM
		SELECT	*
  		FROM 	GTAPINVTXNMONITORTBL_CUSTOM
  		WHERE 	INVESTORTYPE = ipInvestorType;
		DELETE FROM GTAPINVTXNMONITORTBL_CUSTOM WHERE 	INVESTORTYPE = ipInvestorType;
      --IFS-ORA692 :: FCIS 6.5.0.0.0$HSBCHK_R43 :: Usha :: 2-Dec-2013:: start
      Execute Immediate 'Truncate Table GTAPINVTXNMONITORHDRTBL_CUSTOM REUSE Storage';
      Execute Immediate 'Truncate Table GTAPINVTXNMONITORFTRTBL_CUSTOM REUSE Storage';
      Dbg('inserting into GTAPINVTXNMONITORHDRTBL_CUSTOM' );
      --Vijay@HSBC UAT/QC12604/4762 Starts
      --insert into GTAPINVTXNMONITORHDRTBL_CUSTOM (keystring,INVESTORTYPE) values (pkgkeystring,' ');
      --Malar UAT/5121 23-feb-2015 Start
      --insert into GTAPINVTXNMONITORHDRTBL_CUSTOM (keystring,INVESTORTYPE) values (pkgkeystring,ipInvestorType);
      Insert into GTAPINVTXNMONITORHDRTBL_CUSTOM (keystring,INVESTORTYPE,FIELDNAME) values
      (pkgkeystring,ipInvestorType,'Investor Name(Legal Name),CIF ID,UH ID,Fund ID,Fund Name,Transaction Type,Transaction Date,Dealing Date,Transaction No,Fund Base Currency,Transaction Mode-Amount or Unit,Amount in Transaction Currency,Amount in Fund base Currency,FBC Amount converted to USD,Maker ID,Checker ID,Dealing Frequency of fund,Status of Trade,Transaction Units,Transaction Extraction Criteria,Investor Type');
      --Malar UAT/5121 23-feb-2015  End
      --Vijay@HSBC UAT/QC12604/4762 Ends
      --IFS-ORA692 :: FCIS 6.5.0.0.0$HSBCHK_R43 :: Usha :: 2-Dec-2013:: end
    	COMMIT;
			Dbg('ipInvestorType '||ipInvestorType);
			select datetoday into pkgDatetoday from sysparamtbl;
			Dbg('pkgDatetoday '||pkgDatetoday);
            FOR EachUHCriteria in c_unitholderFundCur(ipInvestorType) LOOP
     		Dbg('Inside CURSOR1 uhid'||EachUHCriteria.Tuhid);
     		Dbg('Inside CURSOR1 FundID'||EachUHCriteria.FundID);
			Dbg('Inside CURSOR1 Criteriatype'||EachUHCriteria.Criteriatype);
			Dbg('Inside CURSOR1 Percentage'||EachUHCriteria.Percentage);
     		--Criteria for which first Sub txn amt is less than the stored parameter
    		IF 	EachUHCriteria.Criteriatype = 'SUBSCRIPTION' AND EachUHCriteria.Criterianumber = 1 AND EachUHCriteria.Percentage > 0 Then
		    	--Fundid is required Fund Cursor required
		    		Dbg('Inside Criteria 1');
		    	BEGIN
      				SELECT	DISTINCT transactionnumber
                    		--,DECODE(TRANSACTIONMODE,'A',amountapplied, unitsapplied * declarednav) * (EachUHCriteria.Percentage / 100)
                    		,DECODE(TRANSACTIONMODE,'A',DECODE(Allotedflag,'Y',DECODE(Transactiontype,'02',NetAmtinFBCCY,amountapplied),amountapplied), unitsapplied * declarednav) * (EachUHCriteria.Percentage / 100)
					INTO	pkgtxnnum
                    		,pkgtxnamt -- First Subscription Amount
					FROM	( SELECT	transactionnumber
										,transactionmode
                            			,txn_save_time
                            			,amountapplied
                            			,unitsapplied
                            			,fundid
                            			,Allotedflag,Frompricedate,Transactiontype,NetAmtinFBCCY
                            			--Sandip @HSBC 2850-12-05-2011
                            			--,RANK() OVER (ORDER BY nvl(txn_save_time,Maker_Dt_STAMP) ASC,transactionnumber ASC) savetime_rank --Ashok@HSBC FCIS6.5 UAT/2850--NVL,TxnNo sort added
                            			,RANK() OVER (ORDER BY nvl(txn_save_time,Maker_Dt_STAMP) ASC,SUBSTR(transactionnumber,3,length(transactionnumber))ASC) savetime_rank --Ashok@HSBC FCIS6.5 UAT/2850--NVL,TxnNo sort added
                            			--Sandip @HSBC 2850-12-05-2011
                            			FROM
                            	           (SELECT transactionnumber,transactionmode
												,txn_save_time,amountapplied
												,unitsapplied,fundid,Maker_Dt_STAMP
												,Allotedflag,Frompricedate,Transactiontype,NetAmtinFBCCY
                                                FROM CONSOLIDATEDTXNTBL where
                                                --Sandip @HSBC 2850-12-05-2011-To Handel transfer in
                                                --Rakesh@HSBC PROD/3403 Start
                                                --DECODE(SUBSTR(TRANSACTIONNUMBER ,1,2),'02',unitholderid,'05',TOUnitholderid)=EachUHCriteria.Tuhid
                                                ((UNITHOLDERID = EachUHCriteria.Tuhid AND Transactiontype = '02') OR (TOUNITHOLDERID = EachUHCriteria.Tuhid AND Transactiontype = '05'))
                                                --Rakesh@HSBC PROD/3403 End
                                                --Sandip @HSBC 2850-12-05-2011-To Handel transfer in
												AND FUNDID = EachUHCriteria.FundID
												AND Transactiontype IN ('02','05')
												AND oldtransactionnumber is null
												--FCIS_12.1.0.0.0$HSBCHK_R1 :: ITR1 :: #294 :: Jaspreet Singh :: 10-SEP-2016 :: starts
												AND Auth_Stat='A'
												--FCIS_12.1.0.0.0$HSBCHK_R1 :: ITR1 :: #294 :: Jaspreet Singh :: 10-SEP-2016 :: ends
												--Sandip @HSBC6.5 /2850-6576-start
												--AND Maker_Dt_STAMP=pkgDatetoday as system has to consider intial suscription not based on Maker_Dt_STAMP
												/*UNION ALL
												SELECT  transactionnumber,transactionmode
												,txn_save_time,amountapplied
												,unitsapplied,fundid,Maker_Dt_STAMP
												,'N'AS Allotedflag,Frompricedate,Transactiontype,NetAmtinFBCCY
												--,RANK() OVER (ORDER BY nvl(txn_save_time,Maker_Dt_STAMP) ASC,transactionnumber ASC) savetime_rank --Ashok@HSBC FCIS6.5 UAT/2850--NVL,TxnNo sort added
												FROM UNAUTHCONSOLIDATEDTXNTBL where
												--Sandip @HSBC 2850-12-05-2011-To Handel transfer in
												--Rakesh@HSBC PROD/3403 Start
												--DECODE(SUBSTR(TRANSACTIONNUMBER ,1,2),'02',unitholderid,'05',TOUnitholderid)=EachUHCriteria.Tuhid
												((UNITHOLDERID = EachUHCriteria.Tuhid AND Transactiontype = '02') OR (TOUNITHOLDERID = EachUHCriteria.Tuhid AND Transactiontype = '05'))
												--Rakesh@HSBC PROD/3403 End
												--Sandip @HSBC 2850-12-05-2011-To Handel transfer in
												AND FUNDID = EachUHCriteria.FundID
												AND Transactiontype IN('02','05')
												AND oldtransactionnumber is null
												--AND MakerDate=pkgDatetoday as system has to consider intial suscription not based on makerdate
                                                --Sandip @HSBC6.5 /2850-6576-End */ --Comment as part of HSBC Upgrade UNAUTHCONSOLIDATEDTXNTBL does not exists
                                             ) X

                            ) a, FUNDPRICEHDRTBL b
                  	WHERE	savetime_rank = 1
      						AND	a.fundid = b.fundid
      						AND	b.ONCE_AUTH = 'Y'
							And 	b.RECORD_STAT = 'O' --HSBC UPGRADE
      						--Sandip @HSBC6.5 /2850--start
      						AND  b.Fundid = EachUHCriteria.Fundid
      						--Sandip @HSBC6.5 /2850--End
                   			--AND b.Latestprice <> 0;
                   			AND (( b.Latestprice<> 0 AND NVL(a.allotedflag,'N')<>'Y') OR (b.effectivedate =a.Frompricedate AND NVL(a.allotedflag,'N')<>'N'));
                   	Dbg('After first select - TransactionNumber');
      				IF	pkgtxnamt > 0
						THEN
						Dbg('Inside TxnAmount greater than zero');
						--Sandip @HSBC6.5 /2850--start
						FOR EachRecord0 in c_TxnAmount(
								                       EachUHCriteria.Tuhid
								                       ,'02'
								                       --Sandip @HSBC6.5 /2850--start
								                       ,EachUHCriteria.Fundid) Loop
								                       --Sandip @HSBC6.5 /2850--End
						         pkgAmounttoCompare :=  EachRecord0.ttxnamt;
						         pkgtxnnum :=  EachRecord0.TransactionNumber;

								IF	pkgtxnamt < pkgAmounttoCompare
								THEN
                                 Dbg('pkgtxnnum'||pkgtxnnum);
                                 Dbg('pkgAmounttoCompare'||pkgAmounttoCompare);
                                 Dbg('pkgtxnamt'||pkgtxnamt);

								spInsertData(
								EachUHCriteria.Tuhid
								,'02'
								,EachUHCriteria.Criteria
								,EachUHCriteria.Investortype
								,null
								,pkgtxnnum
								,pkgDatetoday
								);
								END IF;

						End Loop;
						Dbg('After the Greater than zero check');
                 	END IF;
       			EXCEPTION
	     			WHEN NO_DATA_FOUND THEN
	     			--FCIS_14.7.0.0.0$HSBCMINT_Sonar Change  :: Chinmaya:: 14-feb-2024 :: Start
					--NULL;
					--FCIS_14.7.0.0.0$HSBCMINT_Sonar Change  :: Chinmaya:: 14-feb-2024 :: End
	     			Dbg('Inside No data found and skip1');

	     			WHEN OTHERS THEN
	     			--FCIS_14.7.0.0.0$HSBCMINT_Sonar Change  :: Chinmaya:: 14-feb-2024 :: Start
					--NULL;
					--FCIS_14.7.0.0.0$HSBCMINT_Sonar Change  :: Chinmaya:: 14-feb-2024 :: End
	     			Dbg(' Records not Found for Initial Subscription Transaction percentage : '||SUBSTR(SQLERRM,1,150));
      			END;
    		END IF;


      		--Criteria for which Sub Amount is more or equal to stored percentage of total units
    		IF 	EachUHCriteria.Criteriatype = 'SUBSCRIPTION' AND EachUHCriteria.Criterianumber = 2 AND EachUHCriteria.Percentage > 0
    			Then
    			Dbg('Inside Criteria 2');
    			----Sandip@HSBC FCIS6.5 UAT/2850 --start out side the Loop
                        --Fundid Cursor is required
                BEGIN
						SELECT	NVL((sum(A.UNITBALANCE + A.BLOCKEDUNITS + A.PROVISIONALUNITS) * B.DECLAREDNAV * (EachUHCriteria.Percentage / 100)),0)
						INTO 	pkgAmounttoCompare
						FROM 	UNITHOLDERFUNDTBL A
								,FUNDPRICEHDRTBL B
						WHERE	A.FUNDID = B.FUNDID
								--Sandip @HSBC6.5 /2850--start
								AND  b.Fundid = EachUHCriteria.Fundid
								--Sandip @HSBC6.5 /2850--End
								AND	B.latestprice <> 0
								AND	A.UNITHOLDERID = EachUHCriteria.tUHID
						--Thulasiram.s - IFS1796 - IUT - Fix#1 - 03/jan/2011 - Start
						GROUP BY	B.DECLAREDNAV;

					----Sandip@HSBC FCIS6.5 UAT/2850 --start out side the Loop
						FOR EachRecord1 in c_TxnAmountSubseq(EachUHCriteria.tuhid,'02',EachUHCriteria.Fundid) Loop
                            Dbg('Inside sub criteria 2 Ttxnamt '||EachRecord1.TransactionNumber);
							Dbg('Inside sub criteria 2 Ttxnamt '||EachRecord1.Ttxnamt);
							Dbg('Inside sub criteria2 pkgAmounttoCompare'||pkgAmounttoCompare);
							IF 	EachRecord1.Ttxnamt > pkgAmounttoCompare
								Then
									spInsertData(
										EachUHCriteria.Tuhid
										,'02'
										,EachUHCriteria.Criteria
										,EachUHCriteria.Investortype
										,null
										,EachRecord1.TransactionNumber----Sandip@HSBC FCIS6.5 UAT/2850 --TransactionNumber
										,pkgDatetoday
										);
							End IF;
						END LOOP;
				EXCEPTION
					WHEN NO_DATA_FOUND THEN
						--FCIS_14.7.0.0.0$HSBCMINT_Sonar Change  :: Chinmaya:: 14-feb-2024 :: Start
						--NULL;
						--FCIS_14.7.0.0.0$HSBCMINT_Sonar Change  :: Chinmaya:: 14-feb-2024 :: End
						Dbg(' No data found and skip2 ' );
					WHEN OTHERS THEN
						--FCIS_14.7.0.0.0$HSBCMINT_Sonar Change  :: Chinmaya:: 14-feb-2024 :: Start
						--NULL;
						--FCIS_14.7.0.0.0$HSBCMINT_Sonar Change  :: Chinmaya:: 14-feb-2024 :: End
						Dbg(' Records not Found for Subscription Transcation Amt in Percentage: '||SUBSTR(SQLERRM,1,150));
				END;

     		END IF;
     	End Loop;


		FOR EachUHCriteria in c_unitholderid(ipInvestorType) LOOP
    		--Criteria for which subscription txns are undertaken within a period--No change
     		IF EachUHCriteria.Criteriatype = 'SUBSCRIPTION'
     			AND EachUHCriteria.Criterianumber = 3
     			AND EachUHCriteria.Period > 0
     			Then
     			For EachUHSUBS IN    C_DEALINGDATESUBS (EachUHCriteria.Tuhid) Loop
   					  --Sandip @HSBC6.5 /2850-18-03-2011-start
						--IFS-ORA692 :: FCIS 6.5.0.0.0$HSBCHK_R43 :: Usha :: 2-Dec-2013:: start
						 Dbg ('before DealingDate----'||EachUHSUBS.DealingDate);
						 Dbg ('Periodicityapplicable----'||EachUHCriteria.Periodicityapplicable);
						 if EachUHCriteria.Periodicityapplicable = 1 then
							Dbg ('here in Periodicityapplicable 1');
						   if not sfgetPriceDate(EachUHSUBS.fundid,tPriceDate) then
							  Dbg ('failed here sfgetPriceDate');
						   end if;
							  Dbg ('tPriceDate----'||tPriceDate);
							  EachUHSUBS.DealingDate:=tPriceDate;
							  tPriceDate:=null;
						 end if;
						 Dbg ('after DealingDate----'||EachUHSUBS.DealingDate);
						 --IFS-ORA692 :: FCIS 6.5.0.0.0$HSBCHK_R43 :: Usha :: 2-Dec-2013:: end
					   For EachUH IN C_SUBTRANSPERIOD(EachUHSUBS.uhid
					                                  ,EachUHSUBS.fundid
					                                  ,EachUHSUBS.DealingDate
					                                  ,EachUHCriteria.Period) Loop
					  --Sandip @HSBC6.5 /2850-18-03-2011-End

									   spInsertData(
											EachUHCriteria.Tuhid
											,'02'
											,EachUHCriteria.Criteria
											,EachUHCriteria.Investortype
											--Sandip @HSBC6.5 /2850-start
											,0
											,EachUH.TransactionNumber
											,EachUH.Maker_Dt_STAMP
											--Sandip @HSBC6.5 /2850-End
											);

						  End Loop;
                  End Loop;
	    	End IF;

			-- Criteria for which Red date is within a period of linked sub--
			IF	EachUHCriteria.Criteriatype = 'REDEMPTION'
				AND EachUHCriteria.Criterianumber = 1
				AND EachUHCriteria.Period > 0
				Then
				FOR Eachtxn in c_RedLinkSub(
						EachUHCriteria.Tuhid
						,EachUHCriteria.Period
						) loop
						   --Sandip @HSBC6.5 /2850-Start
                           tcountInsert:=0;
                         --IFS-ORA692 :: FCIS 6.5.0.0.0$HSBCHK_R43 :: Usha :: 2-Dec-2013:: start
                         Dbg(' Periodicityapplicable-------'||EachUHCriteria.Periodicityapplicable);
                         Dbg(' before Eachtxn.DealingDate-------'||Eachtxn.DealingDate);
                         if EachUHCriteria.Periodicityapplicable = 1 then
                               Dbg('inside Periodicityapplicable-------');
                         begin
                           select fundid
                             into tfundid
                             from consolidatedtxntbl
                            where transactionnumber =
                                  Eachtxn.TransactionNumber
								--FCIS_12.1.0.0.0$HSBCHK_R1 :: ITR1 :: #294 :: Jaspreet Singh :: 10-SEP-2016 :: starts
									AND Auth_Stat='A'
									;
									--FCIS_12.1.0.0.0$HSBCHK_R1 :: ITR1 :: #294 :: Jaspreet Singh :: 10-SEP-2016 :: ends;
                               exception
                                 when others then
                                   Dbg('failed here exception when others -------');
						   end;
                           Dbg('tfundid-------' || tfundid);
                           if not sfgetPriceDate(tfundid, tPriceDate) then
                             Dbg('failed here sfgetPriceDate-------');
                           end if;
                           Dbg('tPriceDate-------' || tPriceDate);
                           Eachtxn.DealingDate := tPriceDate;
                           tPriceDate          := null;
                         end if;
                         Dbg(' after Eachtxn.DealingDate-------'||Eachtxn.DealingDate);
                         --IFS-ORA692 :: FCIS 6.5.0.0.0$HSBCHK_R43 :: Usha :: 2-Dec-2013:: end
                          FOR  EachDealingRec IN  C_LINKEDSUBDEALDATE( Eachtxn.TransactionNumber
																						   ,EachUHCriteria.Tuhid
																						   ,EachUHCriteria.Period
																						   ,Eachtxn.DealingDate
																						   ) Loop
						      tcountInsert := 1;
                           End LOOP;
						   Dbg('tcountInsert'||tcountInsert);
						   IF tcountInsert=1 THEN
								FOR  EachDealingRec IN  C_LINKEDSUBDEALDATE( Eachtxn.TransactionNumber
																								,EachUHCriteria.Tuhid
																								,EachUHCriteria.Period
																								,Eachtxn.DealingDate
																								) Loop
										spInsertData(
								        --Sandip@HSBC for 2850/6591
								        EachDealingRec.Unitholderid
										--EachUHCriteria.Tuhid
										--Sandip@HSBC for 2850/6591
										,NULL
										,EachUHCriteria.Criteria
										,EachUHCriteria.Investortype
										,0
										,EachDealingRec.Transactionnumber
										,EachDealingRec.Maker_Dt_STAMP
										);
								END LOOP;
						   END IF;
                   END Loop;
                   --Sandip @HSBC6.5 /2850-End

					/*spInsertData(
						EachUHCriteria.Tuhid
						,'03'
						,EachUHCriteria.Criteria
						,EachUHCriteria.Investortype
						,null
						,Eachtxn.Transactionnumber
						,pkgDatetoday
						);

					FOR Eachtxnnum in (
							Select	linktxnnumber as tlinktxnnum,LinkTxnDate
							from	AGEINGHIERARCHYTBL
							where 	transactionnumber = Eachtxn.Transactionnumber
							) loop

						spInsertData(
							EachUHCriteria.Tuhid
							,'02'
							,EachUHCriteria.Criteria
							,EachUHCriteria.Investortype
							,null
		    				--Thulasiram.s - IFS1796 - IUT - Fix#2 - 05/jan/2011 - Start
							--,tlinktxnnum
		    				,Eachtxnnum.tlinktxnnum
		    				--Thulasiram.s - IFS1796 - IUT - Fix#2 - 05/jan/2011 - End
		    				,Eachtxnnum.LinkTxnDate
							);
					End loop;
				End loop;*/
			End IF;

			--Criteria for which Redemption amount exceeds a specific value
			IF	EachUHCriteria.Criteriatype = 'REDEMPTION'
				AND EachUHCriteria.Criterianumber = 2
				AND EachUHCriteria.Valuetobecompared > 0
				Then

				FOR EachRecord1 in c_TxnAmount(
						EachUHCriteria.tUHID
						,'03'
						) loop
					Dbg('Inside RED CRITERIA2 Eachtxn.Ttxnamt'||EachRecord1.Ttxnamt);
					Dbg('Inside RED CRITERIA2 EachCriteria.Valuetobecompared'||EachUHCriteria.Valuetobecompared);
        			IF 	EachRecord1.Ttxnamt > EachUHCriteria.Valuetobecompared
        				then

        				spInsertData(
        					EachUHCriteria.Tuhid
        					,'03'
        					,EachUHCriteria.Criteria
        					,EachUHCriteria.Investortype
        					,EachUHCriteria.Period
        					--,null
        					,EachRecord1.TransactionNumber----Sandip@HSBC FCIS6.5 UAT/2850 --TransactionNumber
        					,pkgDateToday
        					);
        			END IF;
    			end loop;
   			End IF;

        	-- Criteria for which Redemption Price is less than Original Sub Price
   			IF	EachUHCriteria.Criteriatype = 'REDEMPTION'

   				AND EachUHCriteria.Criterianumber = 3
   				Then
    			FOR EachRedLoss in c_RedLoss(
    					EachUHCriteria.Tuhid
    					) Loop

    				BEGIN
     					SELECT	allocationprice
     					into 	pkgRedNAV
     					from 	ALLOCATIONTBL
     					WHERE 	Transactionnumber = EachRedLoss.Transactionnumber
     					;

     					SELECT	avg(allocationprice)
     					into 	pkgsubnav
     					from	ALLOCATIONTBL
     					WHERE	transactionnumber in (
     								select	linktxnnumber
     								from 	AGEINGHIERARCHYTBL
     								where	transactionnumber = EachRedLoss.Transactionnumber
     								);

          				IF	pkgRedNAV < pkgsubnav
          					then

				        	spInsertData(
				        		EachUHCriteria.Tuhid
				        		,'03'
				        		,EachUHCriteria.Criteria
				        		,EachUHCriteria.Investortype
				        		,null
				        		,EachRedLoss.Transactionnumber
				        		,pkgDateToday
				        		);

							For Eachtxnnum in (
									--Sandip@HSBC UAT/2850/6405
									Select a.TransactionNumber as tlinktxnnum , a.Maker_Dt_STAMP From Consolidatedtxntbl a where
									exists  (Select 1
									--Sandip@HSBC UAT/2850/6405
									from 	AGEINGHIERARCHYTBL
									where 	transactionnumber = EachRedLoss.Transactionnumber
									AND     LinkTxnNumber=a.TransactionNumber
									--FCIS_12.1.0.0.0$HSBCHK_R1 :: ITR1 :: #294 :: Jaspreet Singh :: 10-SEP-2016 :: starts
									AND Auth_Stat='A'
									--FCIS_12.1.0.0.0$HSBCHK_R1 :: ITR1 :: #294 :: Jaspreet Singh :: 10-SEP-2016 :: ends
									and exists (select 1 from GTAPINVTXNMONITORTBL_CUSTOM
												where transactionnumber = EachRedLoss.Transactionnumber
												and txnextractcriteria = EachUHCriteria.Criteria
												and investortype = EachUHCriteria.Investortype )
									) )loop

										spInsertData(
											EachUHCriteria.Tuhid
											,'02'
											,EachUHCriteria.Criteria
											,EachUHCriteria.Investortype
											,null
											--Thulasiram.s - IFS1796 - IUT - Fix#3 - 05/jan/2011 - Start
											--,tlinktxnnum
											,Eachtxnnum.tlinktxnnum
											--Thulasiram.s - IFS1796 - IUT - Fix#3 - 05/jan/2011 - End
											--Sandip@HSBC UAT/2850/6405
											,Eachtxnnum.Maker_Dt_STAMP
											--Sandip@HSBC UAT/2850/6405
											);
							end loop;
          				End if;
					EXCEPTION
						WHEN OTHERS THEN
						--FCIS_14.7.0.0.0$HSBCMINT_Sonar Change  :: Chinmaya:: 14-feb-2024 :: Start
						--NULL;
						--FCIS_14.7.0.0.0$HSBCMINT_Sonar Change  :: Chinmaya:: 14-feb-2024 :: End
						Dbg(' Records not found for Redemption on Loss: '||SUBSTR(SQLERRM,1,150));
					END;
          		End loop;
    		End IF;

        	-- Criteria for Transactions done after UH Information Change
    		IF	EachUHCriteria.Criteriatype = 'REDEMPTION'
    			AND EachUHCriteria.Criterianumber = 4
    			AND EachUHCriteria.Period > 0
    			Then

        		For Eachuhinfo in c_uhinfochange(
        				EachUHCriteria.Tuhid
        				,EachUHCriteria.Period
        				) loop

         			spInsertData(
         				EachUHCriteria.Tuhid
         				,null
         				,EachUHCriteria.Criteria
         				,EachUHCriteria.Investortype
         				,null
         				,null
         				,pkgDateToday
         				);
        		end loop;
    		end if;
        --IFS-ORA692 :: FCIS 6.5.0.0.0$HSBCHK_R43 :: Usha :: 2-Dec-2013:: START
        --The redemption value will be checked against a percentage (static data) of original subscription amount.
        -- If the redemption value > the percentage (static data) of original subscription amount the transaction will be extracted.
		--Vijay@HSBC UAT/QC13708/5030 Starts
          --Dbg('EachUHCriteria.Criteriatype---'||EachUHCriteria.Criteriatype);
          --Dbg('EachUHCriteria.Criterianumber ----'||EachUHCriteria.Criterianumber );
          --Dbg('EachUHCriteria.Percentage----'||EachUHCriteria.Percentage);

		--IF	EachUHCriteria.Criteriatype = 'REDEMPTION'
			--AND EachUHCriteria.Criterianumber = 5
			--AND EachUHCriteria.Percentage > 0 Then

				--Dbg('here in REDEMPTION and Criterianumber 5');

				--FOR EachTxn IN c_redemtionCrt5(EachUHCriteria.tUHID) LOOP

						--Dbg('EachTxn.Txnnumber------'||EachTxn.Txnnumber);
						--Dbg('EachTxn.LinkTxnnumber------'||EachTxn.LinkTxnnumber);
						--pkgRedAmttoCompare:=0;
						--pkgSubAmounttoCompare:=0;

						--BEGIN

							--for EachRedRec in c_TxnAmountCrt5(EachTxn.Txnnumber) loop
									--pkgRedAmttoCompare:=EachRedRec.Ttxnamt;
							--end loop;

							--Dbg('pkgRedAmttoCompare   ----- '||pkgRedAmttoCompare);

							--for EachSubRec in c_TxnAmountCrt5(EachTxn.LinkTxnnumber) loop
									--pkgSubAmounttoCompare:=EachSubRec.Ttxnamt;
							--end loop;

							--Dbg(' before pkgSubAmounttoCompare----- '||pkgSubAmounttoCompare);
							--Dbg(' before Percentage----- '||EachUHCriteria.Percentage);

							--pkgSubAmounttoCompare :=  pkgSubAmounttoCompare * (EachUHCriteria.Percentage / 100);

							--Dbg('after pkgSubAmounttoCompare----- '||pkgSubAmounttoCompare);

								--IF pkgRedAmttoCompare > pkgSubAmounttoCompare THEN

									--Dbg('inserting here    ----- ');
									--spInsertData(
												--EachUHCriteria.Tuhid
												--,'03'
												--,EachUHCriteria.Criteria
												--,EachUHCriteria.Investortype
												--,NULL
												--,EachTxn.Txnnumber
												--,pkgDatetoday
												--);
								--End IF;

						--EXCEPTION
						--WHEN NO_DATA_FOUND THEN
							--NULL;
							--Dbg(' No data found and skip REDEMPTION 5 ' );
						--WHEN OTHERS THEN
							--NULL;
							--Dbg('Criterianumber 5- Records not Found for Redemption Transcation Amt in Percentage: '||SUBSTR(SQLERRM,1,150));
						--END;
			--END LOOP;
		--End IF;
		--Vijay@HSBC UAT/QC13708/5030 Ends
        --The redemption value will be checked against a percentage (static data) of current holdings.
        --If the redemption value > the percentage (static data) of current holdings the transaction will be extracted.
		--Vijay@HSBC UAT/QC13708/5030 Starts
			--IF	EachUHCriteria.Criteriatype = 'REDEMPTION'
				--AND EachUHCriteria.Criterianumber = 6
				--AND EachUHCriteria.Percentage > 0  Then

				--Dbg('here in REDEMPTION and Criterianumber 6');

				--For EachFund in c_fundid(EachUHCriteria.tUHID) loop
				--	Dbg('uh id------'||EachUHCriteria.tUHID);
				--	Dbg('Fundid------'||EachFund.Fundid);
				--	pkgAmounttoCompare:=0;
				--	BEGIN
				--			SELECT	NVL((sum(A.UNITBALANCE + A.BLOCKEDUNITS + A.PROVISIONALUNITS) * B.DECLAREDNAV * (EachUHCriteria.Percentage / 100)),0) INTO 	pkgAmounttoCompare
				--			FROM 	UNITHOLDERFUNDTBL A
				--					,FUNDPRICEHDRTBL B
				--			WHERE	A.FUNDID = B.FUNDID
				--						AND  b.Fundid = EachFund.Fundid
				--						AND	B.latestprice <> 0
				--						AND	A.UNITHOLDERID = EachUHCriteria.tUHID
				--						GROUP BY	B.DECLAREDNAV;

				--			FOR EachRecord1 IN c_TxnAmountRed(EachUHCriteria.tuhid
				--												,'03'
				--												,EachFund.Fundid) Loop

				--				Dbg('Inside REDEMPTION criteria 6 TransactionNumber '||EachRecord1.TransactionNumber);
				--				Dbg('Inside REDEMPTION criteria 6 Ttxnamt '||EachRecord1.Ttxnamt);
				--				Dbg('Inside REDEMPTION criteria 6 pkgAmounttoCompare'||pkgAmounttoCompare);

				--					IF 	EachRecord1.Ttxnamt > pkgAmounttoCompare THEN

				--						Dbg('INSERTING DATA HERE ');
				--						spInsertData(   EachUHCriteria.Tuhid
				--										,'03'
				--										,EachUHCriteria.Criteria
				--										,EachUHCriteria.Investortype
				--										,null
				--										,EachRecord1.TransactionNumber
				--										,pkgDatetoday
				--										);
				--					End IF;
				--			END LOOP;
				--	EXCEPTION
				--	WHEN NO_DATA_FOUND THEN
				--		NULL;
				--		Dbg(' No data found and skip REDEMPTION 6 ' );
				--	WHEN OTHERS THEN
				--		NULL;
				--		Dbg('Criterianumber 6- Records not Found for Redemption Transcation Amt in Percentage: '||SUBSTR(SQLERRM,1,150));
				--	END;
				--END LOOP;
			--End IF;
			--Vijay@HSBC UAT/QC13708/5030 Ends
			--IFS-ORA692 :: FCIS 6.5.0.0.0$HSBCHK_R43 :: Usha :: 2-Dec-2013:: END
        	--Criteria for transactions which exceeds the volume in a period
    		IF	EachUHCriteria.Criteriatype = 'TRADEVOLUME'
    			AND EachUHCriteria.Criterianumber = 1
    			AND EachUHCriteria.Period > 0
    			Then

       			Dbg('EachUHCriteria.Tuhid'||EachUHCriteria.Tuhid||'EachUHCriteria.Period'||EachUHCriteria.Period);

        		For EachFund IN C_TradeVolFund(EachUHCriteria.Tuhid) Loop
						IF EachUHCriteria.Period > 0 Then

						        --Sandip@HSBC 2850/6601 as they are looking for from price date based on Applicationdate,Period and holiday
								Begin
										Select FPKEY into PkModuleid from defaultstbl
										--WHERE Fpkey LIKE 'FMG%';  --HSBC UPgrade Sujith Gopi Fix.
										WHERE Fpkey = ipmodleid;
								Exception
										WHEN NO_DATA_FOUND THEN
										Dbg('Module Exception');
								End;
								tcount := EachUHCriteria.Period;
								--IFS-ORA692 :: FCIS 6.5.0.0.0$HSBCHK_R43 :: Usha :: 2-Dec-2013:: start
								--tDate  :=pkgDatetoday;
								 Dbg('EachUHCriteria.Periodicityapplicable----'||EachUHCriteria.Periodicityapplicable);
								if EachUHCriteria.Periodicityapplicable = 0  then
									 tDate  :=pkgDatetoday;
									 Dbg('HERE1 @@@@@@@@@@@@@@@'||tDate);
								else
									 if not sfGetPriceDate(EachFund.fundid,tDate) then
											Dbg('Failed in sfGetDate');
									 end if;
									 Dbg('HERE2 @@@@@@@@@@@@@@@'||tDate);
								end if;
								--IFS-ORA692 :: FCIS 6.5.0.0.0$HSBCHK_R43 :: Usha :: 2-Dec-2013:: end
								tFinalDatestring:=TO_CHAR(tDate);
								Loop
										blnFundholiday:=FALSE;
										spFmgGetPrevWorkDate(tDate
													,1
													,tPrevWorkingdate
													,pkgError.ErrorCode
													,pkgError.Description
													,PkModuleid
													);
										--Fund holiday need to be consider
										if sfFmgIsHoliday(TO_CHAR(tPrevWorkingdate,'DD-MON-YYYY'),EachFund.Fundid,'F') then
										   blnFundholiday:=True;
										   tcount:=tcount+1;
										End if;
										tDate:=tPrevWorkingdate;
										IF NOT blnFundholiday THEN
										   tFinalDatestring:=tFinalDatestring||'~'|| TO_CHAR(tDate);
										End IF;
										tCount:=tCount-1;
										--Sandip@HSBC/UAT/QC6810/3106
										EXIT WHEN tCount <=1;
										--Sandip@HSBC/UAT/QC6810/3106
								End Loop;

						End IF;
						--Sandip@HSBC 2850/6601

						OPEN c_TradeVol(
								EachUHCriteria.Tuhid
								,EachUHCriteria.Period
								,EachFund.Fundid
								,tFinalDatestring
								);

						FETCH C_TradeVol
						--Sandip@HSBC FCIS6.5 UAT/2850 QC6470
						Bulk collect into 	pkgfrompricedate
								,pkgtxnnumber
								--Sandip@HSBC FCIS6.5 UAT/2850
								,pkgfundid
								--Sandip@HSBC FCIS6.5 UAT/2850
								--Sandip@HSBC/6810/3106
								,pkgMaker_Dt_STAMP;
								--Sandip@HSBC/6810/3106

						Dbg('Inside c_TradeVol%Rowcount '||c_TradeVol%Rowcount);

						if 	c_TradeVol%Rowcount > EachUHCriteria.Valuetobecompared
							then
							FOR I IN pkgtxnnumber.First..pkgtxnnumber.Last Loop
							--Sandip@HSBC FCIS6.5 UAT/2850 QC6470-start
							/*For EachTrade in c_TradeVol(
									EachUHCriteria.Tuhid
									,EachUHCriteria.Period
									) loop*/
							--Sandip@HSBC FCIS6.5 UAT/2850 QC6470-End
								spInsertData(
									EachUHCriteria.Tuhid
									,null
									,EachUHCriteria.Criteria
									,EachUHCriteria.Investortype
									,null
									,pkgtxnnumber(I)
									--Sandip@HSBC/6810/3106
									--pkgDateToday
									,pkgMaker_Dt_STAMP(I)
									--Sandip@HSBC/6810/3106
									);
							end loop;
						end if;
				        CLOSE c_TradeVol;
				End Loop;
    		End IF;
    		--If any of INVESTORTYPE defined with ALLTRANSACTIONS then Extract all transactions, no criterion applied.
    		IF	EachUHCriteria.Criteriatype = 'ALLTRANSACTIONS'
    			AND EachUHCriteria.Criterianumber = 1
    			Then

         				Dbg('pkgDateToday'||pkgDateToday);
         				spInsertData(
         					EachUHCriteria.Tuhid
         					,null
         					,EachUHCriteria.Criteria
         					,EachUHCriteria.Investortype
         					,null
         					,null
         					,pkgDateToday
         					);

    		End IF;
  		END LOOP;  -- End of UHCriteria Loop
      --IFS-ORA692 :: FCIS 6.5.0.0.0$HSBCHK_R43 :: Usha :: 2-Dec-2013:: start
			select count(*)  into t_count from GTAPINVTXNMONITORTBL_CUSTOM where Investortype = ipInvestortype;
				Dbg('t_count---- ' || t_count);
				Dbg('length(t_count)---- ' || length(t_count));
		          if t_count > 0 then

		            Dbg('inserting into GTAPINVTXNMONITORFTRTBL_CUSTOM ');
		            if length(t_count) = 1 then
		              Dbg('here 1 ');
		              t_count := to_char(pkgDatetoday, 'YYYYMMDD') || '0000' || t_count;
		            elsif length(t_count) = 2 then
		              Dbg('here 2 ');
		              t_count := to_char(pkgDatetoday, 'YYYYMMDD') || '000' || t_count;
		            elsif length(t_count) = 3 then
		              Dbg('here 3 ');
		              t_count := to_char(pkgDatetoday, 'YYYYMMDD') || '00' || t_count;
		            elsif length(t_count) = 4 then
		              Dbg('here 4 ');
		              t_count := to_char(pkgDatetoday, 'YYYYMMDD') || '0' || t_count;
		            else
		              Dbg('here 5 ');
		              t_count := to_char(pkgDatetoday, 'YYYYMMDD') || t_count;
		            end if;

		            Dbg('before insert into GTAPINVTXNMONITORFTRTBL_CUSTOM---- ');
		            insert into GTAPINVTXNMONITORFTRTBL_CUSTOM
		            VALUES
		              (pkgkeystring, t_count, ipInvestortype);
		            Dbg('num of rows insert into GTAPINVTXNMONITORFTRTBL_CUSTOM---- ' || sql%rowcount);
		          else
		            Dbg('count is zero here....... ');
		            --Vijay@HSBC UAT/QC12604/4762 Starts
		            --DELETE FROM GTAPINVTXNMONITORHDRTBL_CUSTOM;
		            --DELETE FROM GTAPINVTXNMONITORFTRTBL_CUSTOM;
		            insert into GTAPINVTXNMONITORFTRTBL_CUSTOM VALUES (pkgkeystring, t_count, ipInvestortype);
		            --Vijay@HSBC UAT/QC12604/4762 Ends
			  end if;
      --IFS-ORA692 :: FCIS 6.5.0.0.0$HSBCHK_R43 :: Usha :: 2-Dec-2013:: end
  		--Sandip@HSBC/6810/3106
		pkgError.ErrorCode          :=  'I-SUCCESS';
		pkgError.Description        :=  'Success full completion of Txnmonitoring process';
		pkgError.ErrorNumber        :=   20058 ;
		pkgError.ProcedureName      :=  'SPGTAPINVTXNMONITOR_CUSTOM';
  		spinsertresulttbl(pkgError.ErrorCode ,'GTAPINVTXNMONITORTBL_CUSTOM',pkgError.Description,pkgError.ProcedureName,pkgKeyString,pkgError.ErrorNumber);
  		Commit;
  		--Sandip@HSBC/6810/3106
	Exception
	WHEN OTHERS THEN
		rollback;
		Dbg(SubStr(SQLERRM,1,255));
		pkgError.ErrorCode          :=  'I-FAIL';
		pkgError.Description        :=  SubStr(SQLERRM,1,255);
		pkgError.ErrorNumber        :=  20058 ;
		pkgError.ProcedureName      := 'SPGTAPINVTXNMONITOR_CUSTOM';
		spinsertresulttbl(pkgError.ErrorCode ,'GTAPINVTXNMONITORTBL_CUSTOM',pkgError.Description,pkgError.ProcedureName,pkgKeyString,pkgError.ErrorNumber);
	 	COMMIT;
END SPGTAPINVTXNMONITOR_CUSTOM;
/