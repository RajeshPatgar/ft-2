CREATE OR REPLACE PROCEDURE spSWIFTUploadJobWrapper(IPUSERID   VARCHAR2,
                                                    IPMODULEID VARCHAR2,
                                                    IPMSGINOUT VARCHAR2) IS












































































































































































































  










			
  CURSOR C_OUTRECORDS IS
    SELECT *
      FROM MSTB_DLY_MSG_OUT
     WHERE AUTH_STAT = 'A'
           AND MSG_STATUS IN ('U', 'R')
          
           AND MCS = 'EMS';
          
		  
           



		   

  TERRORCODE SPRESULTTBL.ERRORCODE%TYPE;
  TERRORMSG  SPRESULTTBL.DESCRIPTION%TYPE;
  TMSGOUTREC MSTBS_DLY_MSG_OUT%ROWTYPE;

  
  TKEYSTRING SPRESULTTBL.KEYSTRING%TYPE;
  XMLVALDOC  XMLTYPE;
  P          XMLPARSER.PARSER;
  TXMLDOC    XMLDOM.DOMDOCUMENT;
  TRESULT    SPRESULTTBL%ROWTYPE;
  INVALID_MSG EXCEPTION;
  TVALIDATE       PARAMSTBL.PARAMTEXT%TYPE;
  TXSDREPOSITORY  PARAMSTBL.PARAMTEXT%TYPE;
  TXSDNAME        SWIFTMESSAGECODETBL.XSDNAME%TYPE;
  TPATH           VARCHAR2(255);
  TMSGSTATUS      VARCHAR2(1);
  TFROMENTITYTYPE ENTITYBASETBL.ENTITYTYPE%TYPE;
  TFROMENTITYID   ENTITYBASETBL.ENTITYID%TYPE;
  TMSGTYPE        SWIFTMESSAGECODETBL.FCIS_CODE%TYPE;
  
  TMSGALLOWED        VARCHAR2(1);
  TMSGSWCODE         SWIFTMESSAGECODETBL.SWIFT_CODE%TYPE;
  TMSGREFCODE        SWIFTMAINTENANCETBL.MSG_REFERENCE_CODE%TYPE;
  TMASTERREF         SWIFTTXNDETLOGTBL.MASTERREF%TYPE;
  TPREVREF           SWIFTTXNDETLOGTBL.MASTERREF%TYPE;
  TPREVREFSWCODE     SWIFTMESSAGECODETBL.SWIFT_CODE%TYPE;
  TMAPPEDENTITYTYPE  ENTITYSWIFTPARAMSHDRTBL.MAPPEDENTITYTYPE%TYPE;
  TMAPPEDENTITYID    ENTITYSWIFTPARAMSHDRTBL.MAPPEDENTITYID%TYPE;
  TCOMMUNICATIONMODE ENTITYSWIFTPARAMSDETTBL.COMMUNICATIONMODE%TYPE;
  TMODULEID  ENTITYSWIFTPARAMSHDRTBL.MAPPEDENTITYID%TYPE;
  TCOUNT             NUMBER := 0;
  TNODELIST          XMLDOM.DOMNODELIST;
  TNODE              XMLDOM.DOMNODE;
  INVALID_SMR EXCEPTION;
  TFUNDCOUNT NUMBER := 0;
  TNALOCOUNT NUMBER := 0;
  TREFCOUNT  NUMBER := 0;
  K          NUMBER;
  MESSAGE_REJECTION EXCEPTION;
  TDNADDRESSEXISTS NUMBER;
  TREPAIR_REASON   MSTB_DLY_MSG_IN.REPAIR_REASON%TYPE;
  
  
  
  TABFUNDISIN		   PKGSWIFTOUTGOINGWRAPPER.TY_FUNDISIN;
  VAL_FUNDISIN         PKGSWIFTOUTGOINGWRAPPER.TY_FUNDISIN;
  
  LEN                 NUMBER;
  TCHILDNODES         XMLDOM.DOMNODELIST;
  TCHILDNODE          XMLDOM.DOMNODE;
  TAMCID              FUNDDEMOGRAPHICSTBL.AMCID%TYPE;
  TLEGALENTITY        FUNDDEMOGRAPHICSTBL.LEGALENTITY%TYPE;
  TELECTRONICDEALFLAG ENTITYBASETBL.ELECTRONICDEALFLAG%TYPE := 'N';
  TAPPDATE    SYSPARAMTBL.DATETODAY%TYPE;
   
  TSEGMENTID		  SEGMENTTBL.SEGMENTID%TYPE;
  

  CURSOR C_TXNRECS IS

SELECT A.FUNDIDENTIFICATIONNUMBER
    FROM FUNDDEMOGRAPHICSTBL A, CONSOLIDATEDTXNTBL B
    WHERE A.FUNDID = B.FUNDID
    AND B.OLDTRANSACTIONNUMBER IS NULL
    AND A.LATESTRULE <> 0
    AND EXISTS (SELECT 1
                    FROM SWIFTTXNDETLOGTBL C
                    WHERE C.MASTERREF=TPREVREF
                    AND C.TRANSACTIONNUMBER = B.TRANSACTIONNUMBER)
           AND LATESTRULE <> 0
           AND A.ONCE_AUTH = 'Y'
           AND A.RECORD_STAT = 'O';
  

  
  CURSOR C_TIMEBASEDEVENT IS
    SELECT *
      FROM SWIFTMAINTENANCETBL
     WHERE TRIGGER_METHOD = 'D'
		  
           



		   AND NEXTRUNDATETIME <= SFGETLOCALTIME(IPMODULEID)
		  
           AND NVL(LASTRUNDATE, TO_DATE('31-DEC-1899', 'DD-MON-YYYY')) <=  
           TAPPDATE
           AND MSGTYPE = 'OUT'
           AND ONCE_AUTH = 'Y'
           AND RECORD_STAT = 'O'
       FOR UPDATE OF LASTRUNDATE;

  TNEXTRUNDATETIME    SWIFTMAINTENANCETBL.NEXTRUNDATETIME%TYPE;
  TNEXTRUNSTARTPERIOD SWIFTMAINTENANCETBL.NEXTRUNDATETIME%TYPE;
  TNEXTRUNENDPERIOD   SWIFTMAINTENANCETBL.NEXTRUNDATETIME%TYPE;
  OPERRORCODE         SPRESULTTBL.ERRORCODE%TYPE;
  OPERRORNUMBER       SPRESULTTBL.ERRORNUMBER%TYPE;
  OPERRORDESC         SPRESULTTBL.DESCRIPTION%TYPE;
  TDAY                SWIFTMAINTENANCETBL.DAY%TYPE;
  TACTUALRUNDATETIME  SWIFTMAINTENANCETBL.ACTUALRUNDATETIME%TYPE;
  PKGLASTMINEODTIME   DATE;
  TRUNOUTGOING        BOOLEAN := FALSE;
  

  CURSOR C_OUTEVENTS IS
    SELECT DISTINCT (EVENTCODE)
      FROM EVENTLOGTBL E
     WHERE MODULEID = IPMODULEID
           AND MAKER_DT_STAMP = TAPPDATE
           AND EXISTS (SELECT 1
              FROM SWIFTMAINTENANCETBL M
             WHERE TRIGGER_METHOD = 'E'
                   AND ONCE_AUTH = 'Y'
                   AND RECORD_STAT = 'O'
				   --FCIS_14.7.0.0.1$HSBCHK_Sprint8.9 ::@CONS:: GLOBALTA-21568 :: Sankar :: 22-Feb-2023  Starts
                   AND ((E.EVENTCODE = M.EVENTCODE)
				   OR (pkgGlobal.GTAEnabled  = 1 AND DECODE(SUBSTR(E.EVENTCODE,1,4),'BEME','BEME',E.EVENTCODE) = DECODE(SUBSTR(E.EVENTCODE,1,4),'BEME',SUBSTR( M.EVENTCODE,1,4 ),M.EVENTCODE))
				   )--FCIS_14.7.0.0.1$HSBCHK_Sprint8.9 ::@CONS:: GLOBALTA-21568 :: Sankar :: 22-Feb-2023  Ends
				   );

  CURSOR C_MSGEVENTS(PEVENTCODE SWIFTMAINTENANCETBL.EVENTCODE%TYPE) IS
    SELECT MSG_REFERENCE_CODE,MSGCODE
      FROM SWIFTMAINTENANCETBL
     WHERE TRIGGER_METHOD = 'E'
          
           AND NVL(LASTRUNDATE, TO_DATE('31-DEC-1899', 'DD-MON-YYYY')) <= 
           
          
          PKGLASTMINEODTIME
           --FCIS_14.6.0.0.0$HSBCMINT :: PROD :: HSSIS-28924 :: Shradha :: 20-Apr-2023 :: Starts
		   --AND EVENTCODE = PEVENTCODE
           AND ( (EVENTCODE = PEVENTCODE)
		   OR (PKGGLOBAL.GTAENABLED  = 1 AND DECODE(SUBSTR(EVENTCODE,1,4),'BEME','BEME',EVENTCODE) = DECODE(SUBSTR(EVENTCODE,1,4),'BEME',SUBSTR( PEVENTCODE,1,4 ),PEVENTCODE)))
           --FCIS_14.6.0.0.0$HSBCMINT :: PROD :: HSSIS-28924 :: Shradha :: 20-Apr-2023 :: Ends
           AND MSGTYPE = 'OUT'
           AND ONCE_AUTH = 'Y'
           AND RECORD_STAT = 'O'
       FOR UPDATE OF LASTRUNDATE;

CURSOR C_MSGOUTEVENTS(PEVENTCODE SWIFTMAINTENANCETBL.EVENTCODE%TYPE) IS
    SELECT MSG_REFERENCE_CODE,MSGCODE
      FROM SWIFTMAINTENANCETBL
     WHERE TRIGGER_METHOD = 'E'
           AND EVENTCODE = PEVENTCODE
           AND MSGTYPE = 'OUT'
           AND ONCE_AUTH = 'Y'
           AND RECORD_STAT = 'O';

  

    LVMSTBMSGIN             PKGSWIFTTXNUPLOAD.MSTBINMSG_TY;
    LVMSTBMSGINDMY          PKGSWIFTTXNUPLOAD.MSTBINMSG_TY;
    LVCNT                   NUMBER;
    LVMSGINTBL              PKGSWIFTTXNUPLOAD.MSTBINMSG_TYP;
    EACHREC                 MSTB_DLY_MSG_IN%ROWTYPE;
    LVMSTBOSRMSGIN             PKGSWIFTTXNUPLOAD.MSTBINMSG_TY;
    LVMSTBOSRMSGINDMY          PKGSWIFTTXNUPLOAD.MSTBINMSG_TY;
    LVOSRCNT                   NUMBER;


LVUHCNT                   NUMBER;
LVMSTBUHMSGIN             PKGSWIFTUHUPLOAD.MSTBINMSG_TY;
LVMSTBUHMSGINDMY          PKGSWIFTUHUPLOAD.MSTBINMSG_TY;


LVTXNAGENT        CLIENTCTRYTBL.FUNCTIONAPPLICABLE%TYPE := 0;

  PROCEDURE DBG(P_MSG VARCHAR2) IS
    L_MSG VARCHAR2(32767);
  BEGIN
    L_MSG := 'spSWIFTUploadJobWrapper ==>' || P_MSG;
    DEBUG.PR_DEBUG('UT', L_MSG);
  END DBG;

PROCEDURE PR_SKIP_HANDLER(P_STAGE IN VARCHAR2) IS
BEGIN
  PKGEXTENSIBILITY_CUSTOM.PR_SKIP_HANDLER(P_STAGE);
  PKGEXTENSIBILITY_CLUSTER.PR_SKIP_HANDLER(P_STAGE);
END PR_SKIP_HANDLER;

FUNCTION FN_GETFUNDISIN(IPPREVREF     IN  SWIFTTXNDETLOGTBL.MASTERREF%TYPE,
                        VAL_FUNDISIN OUT PKGSWIFTOUTGOINGWRAPPER.TY_FUNDISIN)
RETURN BOOLEAN IS
CURSOR C_TXNRECS IS
SELECT A.FUNDIDENTIFICATIONNUMBER
    FROM FUNDDEMOGRAPHICSTBL A, CONSOLIDATEDTXNTBL B
    WHERE A.FUNDID = B.FUNDID
    AND B.OLDTRANSACTIONNUMBER IS NULL
    AND A.LATESTRULE <> 0
    AND EXISTS (SELECT 1
                    FROM SWIFTTXNDETLOGTBL C
                    WHERE C.MASTERREF=IPPREVREF
                    AND C.TRANSACTIONNUMBER = B.TRANSACTIONNUMBER)
           AND LATESTRULE <> 0
           AND A.ONCE_AUTH = 'Y'
           AND A.RECORD_STAT = 'O';
BEGIN
DBG('inside fn_getfundisin');
PR_SKIP_HANDLER('PRE_GET_FUNDISIN');
IF NOT PKGEXTENSIBILITY.FN_SKIP_CUSTOM THEN
  IF NOT PKGEXTENSIBILITY_CUSTOM.SFPREFNGETFUNDISIN(IPPREVREF,
                                                   VAL_FUNDISIN) THEN
    DBG('Returned in sfprefngetfundisin of custom');
    RETURN FALSE;
  END IF;
END IF;
IF NOT PKGEXTENSIBILITY.FN_SKIP_CLUSTER THEN
   IF NOT PKGEXTENSIBILITY_CLUSTER.SFPREFNGETFUNDISIN(IPPREVREF,
                                                     VAL_FUNDISIN) THEN
     DBG('Returned in sfprefngetfundisin of cluster');
     RETURN FALSE;
   END IF;
END IF;
IF NOT PKGEXTENSIBILITY.FN_SKIP_KERNEL THEN
  IF C_TXNRECS%ISOPEN THEN
    CLOSE C_TXNRECS;
  END IF;
  K := 0;
  FOR EACHREC IN C_TXNRECS LOOP
    VAL_FUNDISIN(K) := EACHREC.FUNDIDENTIFICATIONNUMBER;
    K := K + 1;
  END LOOP;
  DBG('after assigning values to FundISIN');
END IF;
PR_SKIP_HANDLER('POST_GET_FUNDISIN');
IF NOT PKGEXTENSIBILITY.FN_SKIP_CLUSTER THEN
 IF NOT PKGEXTENSIBILITY_CLUSTER.SFPOSTFNGETFUNDISIN(IPPREVREF,
                                                    VAL_FUNDISIN) THEN
  DBG('Returned in sfpostfngetfundisin of cluster');
  RETURN FALSE;
 END IF;
END IF;
IF NOT PKGEXTENSIBILITY.FN_SKIP_CUSTOM THEN
  IF NOT PKGEXTENSIBILITY_CUSTOM.SFPOSTFNGETFUNDISIN(IPPREVREF,
                                                    VAL_FUNDISIN) THEN
    DBG('Returned in sfpostfngetfundisin of custom');
    RETURN FALSE;
  END IF;
END IF;
RETURN TRUE;
EXCEPTION
WHEN OTHERS THEN
DBG('error in fn_getfundisin.. '||SQLERRM);
RETURN FALSE;
END FN_GETFUNDISIN;

BEGIN
	DBG('Inside spSwiftUploadJobWrapper-OutGoing');
  DBG('pkgLastMinEodtime' || PKGLASTMINEODTIME);
  DBG('HERE INSIDE' || IPMSGINOUT);

  SELECT DATETODAY INTO TAPPDATE FROM SYSPARAMTBL;
  DBG('tAppDate  ::' || TAPPDATE);


SPCMNCHECKCLIENTCTRY('SWIFTTXNAGENT', LVTXNAGENT, PKGGLOBAL.MODULEID);
DBG('lvtxnagent : '||LVTXNAGENT);


  IF IPMSGINOUT = 'I' THEN
		DBG('-------------------INCOMING-------------------');

    
  LOOP 
  LVMSTBMSGIN := LVMSTBMSGINDMY;
  LVCNT := 0;
  LVMSGINTBL := PKGSWIFTTXNUPLOAD.SFGETMSGINREC;
  DBG('Record count for this run is '||LVMSGINTBL.COUNT);
   IF LVMSGINTBL.COUNT > 0 THEN  
   FOR I IN LVMSGINTBL.FIRST..LVMSGINTBL.LAST LOOP
   EACHREC := LVMSGINTBL(I);
    BEGIN
    DBG('start of c_IncRecords loop');
	TFROMENTITYTYPE := NULL;
	TFROMENTITYID := NULL;
	TMAPPEDENTITYTYPE := NULL;
	TMAPPEDENTITYID := NULL;
	TCOMMUNICATIONMODE := NULL;
	TAMCID := NULL;
	
 
   TNALOCOUNT := 0;
   
   IF TABFUNDISIN.COUNT > 0 THEN
      TABFUNDISIN.DELETE;
   END IF;   
   
 

      
      
      IF EACHREC.MCS = 'EMS' THEN
        DBG('calling pkgswiftupload.fn_process_msg_for_upload');
        DBG('Eachrec.DCN0' || EACHREC.DCN);
        IF PKGSWIFTUPLOAD.FN_PROCESS_MSG_FOR_UPLOAD(IPUSERID,
                                                    IPMODULEID,
                                                    'N',
                                                    TERRORCODE,
                                                    TERRORMSG,
                                                    EACHREC.DCN) THEN
          DBG('Eachrec.DCN1' || EACHREC.DCN);
          TMSGSTATUS := 'P';
          TERRORMSG  := 'SUCCESS' || TERRORMSG;
        ELSE
          


























































          TERRORMSG := 'fn_process_msg_for_upload Failed' || TERRORMSG;
        END IF;
        
      ELSE

        BEGIN
          TXSDNAME   := NULL;
          TPATH      := NULL;
          TMSGSTATUS := 'P';
        IF TMSGTYPE NOT IN ('SBO','SMO','RBO','RMO','SWC','OTI','OTO','TIC','TOC','TSR') THEN 
          UPDATE MSTB_DLY_MSG_IN
             SET MSG_STATUS = 'X'
           WHERE DCN = EACHREC.DCN
                 AND AUTH_STAT = 'A';
        END IF; 
          DBG('Updated Mstb_dly_msg_in');
          
          
          DBG('step 1');
          P := XMLPARSER.NEWPARSER;
          DBG('step 2');
          XMLPARSER.SETVALIDATIONMODE(P, FALSE);
          DBG('step 3');
          
          DBG('Eachrec.FormattedMsg  --> '||EACHREC.FORMATTEDMSG);
          XMLPARSER.PARSECLOB(P, EACHREC.FORMATTEDMSG);
          DBG('step 4');
          
          TXMLDOC := XMLPARSER.GETDOCUMENT(P);
          DBG('step 5');
          XMLPARSER.FREEPARSER(P);
          DBG('step 6');
          
          TKEYSTRING := SFGENKEYSTRING(); 
          DBG('step 7');
          DBG('before schema validation' || EACHREC.SWIFT_MSG_TYPE);

          BEGIN

              BEGIN
              SELECT  /*+ result_cache */ FCIS_CODE
                INTO TMSGTYPE
                FROM SWIFTMESSAGECODETBL
               WHERE SWIFT_CODE = EACHREC.SWIFT_MSG_TYPE;
            EXCEPTION
              WHEN NO_DATA_FOUND THEN
                DBG('Swift message is not allowed');
                TREPAIR_REASON        := 'NALO';
                TRESULT.ERRORCODE     := 'E-MSGTYPENA';
                TRESULT.TABLENAME     := 'SwiftMessageCodeTbl';
                TRESULT.DESCRIPTION   := 'Instructing party is not allowed to ask for a status for that specific order';
                TRESULT.PROCEDURENAME := 'spSWIFTUploadJobWrapper';
                TRESULT.ERRORNUMBER   := 20054;
                TMSGSTATUS            := 'E';
                RAISE MESSAGE_REJECTION;
            END;
            DBG('tmsgtype  ' || TMSGTYPE);
            	
            	SELECT /*+ result_cache */ XSDNAME INTO TXSDNAME
            	FROM SWIFTMESSAGECODETBL WHERE FCIS_CODE = TMSGTYPE;
            	
            	
            	
				IF TMSGTYPE NOT IN ('OSR','OCS','OIS','ADC','ASR','TSR','TIS','TSR') THEN
				
					BEGIN
						SELECT  /*+ result_cache */  1
							INTO TMSGALLOWED
							FROM SWIFTMAINTENANCETBL
						 WHERE MSGCODE = TMSGTYPE
									 AND MSGTYPE = 'IN';
					EXCEPTION
						WHEN NO_DATA_FOUND THEN
							DBG('Swift message setup maintenace is not done');
							TREPAIR_REASON        := 'NALO';
							TRESULT.ERRORCODE     := 'E-MSGTYPENA';
							TRESULT.TABLENAME     := 'swiftmaintenancetbl';
							TRESULT.DESCRIPTION   := 'Instructing party is not allowed to ask for a status for that specific order';
							TRESULT.PROCEDURENAME := 'spSWIFTUploadJobWrapper';
							TRESULT.ERRORNUMBER   := 20054;
							TMSGSTATUS            := 'E';
							RAISE MESSAGE_REJECTION;
					END;
            END IF;
			DBG(' EachRec.Sender::'|| EACHREC.SENDER);
			DBG('ipModuleId:'||IPMODULEID);

      DBG('MESGTYPE CHECK --> '||TMSGTYPE);
              
      
      
			IF TMSGTYPE IN ('AOI','AMI','GAC','RAS','SBO','SMO','RBO','RMO','SWC','OTI','OTO','TIC','TOC','TSR') THEN
      
				  BEGIN
				  DBG('reciever check --> '||EACHREC.RECEIVER);
					SELECT  /*+ result_cache */ 1,A.MAPPEDENTITYID
						INTO TDNADDRESSEXISTS, TMODULEID
						FROM ENTITYSWIFTPARAMSHDRTBL A, ENTITYSWIFTPARAMSDETTBL B
					   WHERE A.REFERENCENUMBER = B.REFERENCENUMBER
							 AND INSTALLEDENTITYID =
							 (SELECT INSTALLATIONID
									FROM FCISSCHEMALINKTBL
								   WHERE MODULEID = IPMODULEID)
							AND DNADDRESS = EACHREC.RECEIVER
							AND ENTITYTYPE ='S'
							 AND MAPPEDENTITYTYPE ='Z'
							 
							 AND A.RECORD_STAT='O'
							 AND A.ONCE_AUTH ='Y'
							 
							 AND ROWNUM = 1;
          
					TMSGSTATUS := 'P';
					
					DBG('MODULEID-->'||TMODULEID||'DN CHECK-->'||TDNADDRESSEXISTS||'RECIEVER-->'||EACHREC.RECEIVER);
					EXCEPTION
					  WHEN NO_DATA_FOUND THEN
						
						IF LVTXNAGENT = 0 AND TMSGTYPE IN ('SBO','SMO','RBO','RMO','SWC','OTI','OTO','TIC','TOC','TSR') THEN 
						  TMSGSTATUS := 'P';
						ELSE
						
						  TREPAIR_REASON        := 'NALO';
						  TRESULT.ERRORCODE     := 'E-DNADDRNOTFND';
						  TRESULT.TABLENAME     := 'EntitySWIFTParameterstbl';
						  TRESULT.DESCRIPTION   := 'DN Address not found.';
						  TRESULT.PROCEDURENAME := 'spSWIFTUploadJobWrapper';
						  TRESULT.ERRORNUMBER   := 20054;
						  TMSGSTATUS            := 'E';
						  RAISE MESSAGE_REJECTION;
						
            END IF;
            
					END;
            END IF;
            
		  BEGIN
             DBG('sender check --> '||EACHREC.RECEIVER);
             SELECT  /*+ result_cache */ 1
                INTO TDNADDRESSEXISTS
                FROM ENTITYSWIFTPARAMSHDRTBL A, ENTITYSWIFTPARAMSDETTBL B
               WHERE A.REFERENCENUMBER = B.REFERENCENUMBER
                     AND INSTALLEDENTITYID =
                     (SELECT INSTALLATIONID
                            FROM FCISSCHEMALINKTBL
                           WHERE MODULEID = IPMODULEID)
                     AND DNADDRESS = EACHREC.SENDER
		 
		 AND A.RECORD_STAT='O'
		 AND A.ONCE_AUTH ='Y'
		 
                     AND ROWNUM = 1;
   					DBG('MODULEID-->'||TMODULEID||'  DN CHECK-->'||TDNADDRESSEXISTS||'  SENDER-->'||EACHREC.SENDER);
              TMSGSTATUS := 'P';
            EXCEPTION
              WHEN NO_DATA_FOUND THEN
                
                
                IF TMSGTYPE IN ('OSR','TSR') THEN
                  TMSGSTATUS := 'P';
                ELSE
                  TREPAIR_REASON        := 'NALO';
                  TRESULT.ERRORCODE     := 'E-DNADDRNOTFND';
                  TRESULT.TABLENAME     := 'EntitySWIFTParameterstbl';
                  TRESULT.DESCRIPTION   := 'DN Address not found.';
                  TRESULT.PROCEDURENAME := 'spSWIFTUploadJobWrapper';
                  TRESULT.ERRORNUMBER   := 20054;
                  TMSGSTATUS            := 'E';
                  RAISE MESSAGE_REJECTION;
                END IF;
            END;
            DBG('tDNAddressExist is : ' || TDNADDRESSEXISTS);
            DBG('tMsgStatus  : ' || TMSGSTATUS);

              IF  ( DBMS_LOB.INSTR(EACHREC.FORMATTEDMSG,'\') > 0
                    OR DBMS_LOB.INSTR(EACHREC.FORMATTEDMSG,'~') > 0
                    OR DBMS_LOB.INSTR(EACHREC.FORMATTEDMSG,'^') > 0   )THEN
                DBG('Inside If condition for Invalid Character in Message ');
                  TREPAIR_REASON        := 'NALO';
                  TRESULT.ERRORCODE     := 'E-INVALIDCHARACTER';
                  TRESULT.TABLENAME     := 'EntitySWIFTParameterstbl';
                  TRESULT.DESCRIPTION   := 'Invalid Charater \,^,~  not allowed.';
                  TRESULT.PROCEDURENAME := 'spSWIFTUploadJobWrapper';
                  TRESULT.ERRORNUMBER   := 20054;
                  TMSGSTATUS            := 'E';
                  RAISE MESSAGE_REJECTION;
              END IF;

            IF TMSGSTATUS <> 'E'
	     
               
               
			   AND TMSGTYPE NOT IN( 'OSR' ,'AOI','AMI','GAC','RAS')THEN 
	     
              TNODELIST := XMLDOM.GETELEMENTSBYTAGNAME(TXMLDOC,
                                                       'FinInstrmDtls');

              IF XMLDOM.GETLENGTH(TNODELIST) > 0 THEN
                FOR J IN 0 .. XMLDOM.GETLENGTH(TNODELIST) - 1 LOOP
                  TNODE := XMLDOM.ITEM(TNODELIST, J);
                  TNODE := XMLDOM.GETFIRSTCHILD(TNODE);
                  IF XMLDOM.HASCHILDNODES(TNODE) THEN
                    TCHILDNODES := XMLDOM.GETCHILDNODES(TNODE);
                    LEN         := XMLDOM.GETLENGTH(TCHILDNODES);
                    DBMS_OUTPUT.PUT_LINE('len' || LEN);
                    FOR I IN 0 .. LEN - 1 LOOP
                      TCHILDNODE := XMLDOM.ITEM(TCHILDNODES, I);
                      TABFUNDISIN(J) := XMLDOM.GETNODEVALUE(XMLDOM.GETFIRSTCHILD(TCHILDNODE));
                    END LOOP;
                  END IF;
                END LOOP;
              END IF;
              
              IF TMSGTYPE IN ('RCN',
                              'BCN',
                              'RCO',
                              'SCO',
                              'SCM',
			      
                              'OCR',
							  'SMR',
			      
                              'OCO',
                              'BOC',
                              'RCL',
							  
							  'TOC',
							  'TIC',
							  'TSR',
							  
                              'RMC',
                              'SMC',
                              'SCA','OIS','TIS') THEN
                
                
                IF TMSGTYPE IN ('RCN', 'BCN', 'RCO', 'SCO', 'SCM', 'OCO','OIS','TIS','OCR','SMR') THEN
                
                  
                  TNODELIST := XMLDOM.GETELEMENTSBYTAGNAME(TXMLDOC,
                                                           'RltdRef');
                ELSE
                  
                  DBG('Cancellation Cases');
                  TNODELIST := XMLDOM.GETELEMENTSBYTAGNAME(TXMLDOC,
                                                           'PrvsRef');
                END IF;
                IF XMLDOM.GETLENGTH(TNODELIST) > 0 THEN
                  TNODE := XMLDOM.ITEM(TNODELIST, 0);
                  
                  TNODE := XMLDOM.GETFIRSTCHILD(TNODE);
                  
                  TPREVREF := XMLDOM.GETNODEVALUE(XMLDOM.GETFIRSTCHILD(TNODE));
                  DBG('tPrevRef : ' || TPREVREF);
                ELSE
                  DBG('tPrevRef Null: ' || TPREVREF);
                  TPREVREF := NULL;
                END IF;
                TREFCOUNT := 0;
                SELECT COUNT(1)
                  INTO TREFCOUNT
                  FROM SWIFTTXNHDRLOGTBL A
                 WHERE MASTERREF = TPREVREF;
                DBG('trefCount ' || TREFCOUNT);
                IF NVL(TREFCOUNT, 0) = 0 THEN
                  TREPAIR_REASON        := 'REFE';
                  TRESULT.ERRORCODE     := 'E-CNTCANCEL';
                  TRESULT.TABLENAME     := 'Swifttxndetlogtbl';
                  TRESULT.DESCRIPTION   := 'Request contains an invalid or unrecognised business reference.';
                  TRESULT.PROCEDURENAME := 'spSWIFTUploadJobWrapper';
                  TRESULT.ERRORNUMBER   := 20054;
                  TMSGSTATUS            := 'E';
                  RAISE MESSAGE_REJECTION;
                ELSE
                  IF TABFUNDISIN.COUNT = 0 THEN
				  
                    







					IF NOT FN_GETFUNDISIN(TPREVREF ,TABFUNDISIN) THEN
                     DBG('error in getting tabFundISIN :'||SQLERRM);
                    END IF;
				  
                  END IF;
                END IF;
              END IF;

              DBG('tabFundISIN.COUNT : ' || TABFUNDISIN.COUNT);
              FOR EACHFUND IN 0 .. TABFUNDISIN.COUNT - 1 LOOP
                DBG('tabFundISIN(' || EACHFUND || ')' ||
                    TABFUNDISIN(EACHFUND));
                BEGIN
                  SELECT  /*+ result_cache */ AMCID, LEGALENTITY
                    INTO TAMCID, TLEGALENTITY
                    FROM FUNDDEMOGRAPHICSTBL
                   WHERE FUNDIDENTIFICATIONNUMBER = TABFUNDISIN(EACHFUND)
                         AND LATESTRULE <> 0
                         AND FUNDENABLED <> 0
                         AND ONCE_AUTH = 'Y'
                         AND RECORD_STAT = 'O';
                EXCEPTION
                  WHEN OTHERS THEN
                    TAMCID       := NULL;
                    TLEGALENTITY := NULL;
                END;
                DBG('tAMCID ::' || TAMCID);
                DBG('tLegalEntity ::' || TLEGALENTITY);
                DBG('EachRec.Sender  ::' || EACHREC.SENDER);
				DBG('pkgglobal.Language ::' || PKGGLOBAL.LANGUAGE);

                IF TAMCID IS NOT NULL THEN
                  BEGIN
                    SELECT  /*+ result_cache */ A.ENTITYTYPE,
                           A.ENTITYID,
                           MAPPEDENTITYTYPE,
                           MAPPEDENTITYID,
                           COMMUNICATIONMODE
                      INTO TFROMENTITYTYPE,
                           TFROMENTITYID,
                           TMAPPEDENTITYTYPE,
                           TMAPPEDENTITYID,
                           TCOMMUNICATIONMODE
                      FROM ENTITYSWIFTPARAMSHDRTBL A,
                           ENTITYSWIFTPARAMSDETTBL B
                     WHERE A.INSTALLEDENTITYID =
                           (SELECT INSTALLATIONID
                              FROM FCISSCHEMALINKTBL
                             WHERE MODULEID = IPMODULEID)
                           AND DNADDRESS = EACHREC.SENDER
                           AND ((A.ENTITYTYPE IN ('A', 'N', 'I', 'O') AND
                           ((MAPPEDENTITYTYPE = 'M' AND
                           MAPPEDENTITYID = TAMCID) OR
                           (MAPPEDENTITYTYPE = 'G' AND
                           MAPPEDENTITYID = TLEGALENTITY))) OR
						   -- TAO J2EE :: Khushi :: SubTA_GlobalOrder :: 02-Jul-2024 :: Starts
                           (A.ENTITYTYPE IN ('M', 'G', 'F')))
						   -- TAO J2EE :: Khushi :: SubTA_GlobalOrder :: 02-Jul-2024 :: Ends
                           AND DISABLED = 'N' 
                           AND A.REFERENCENUMBER = B.REFERENCENUMBER
                           AND OUTBOUNDONLY = 'N' 
                           AND ONCE_AUTH = 'Y'
                           AND RECORD_STAT = 'O'
                           AND EXISTS
                     (SELECT  /*+ result_cache */ 1
                              FROM PARAMSTBL C
                             WHERE PARAMCODE = 'SWIFTENTITY'
                                   AND PARAMLANGUAGE = (SELECT LANGUAGECODE FROM LANGSUPPORTTBL WHERE DEFAULTLANG = 1)
                                   AND A.ENTITYTYPE = C.PARAMVALUE)
                           AND ROWNUM = 1;

                    TMSGSTATUS := 'P';
                    
                  EXCEPTION
                    WHEN OTHERS THEN
                      TREPAIR_REASON := 'NALO';
                      DBG('DN Address not found.');
                      TRESULT.ERRORCODE     := 'E-DNADDRNOTFND';
                      TRESULT.TABLENAME     := 'EntitySWIFTParameterstbl';
                      TRESULT.DESCRIPTION   := 'DN Address not found.';
                      TRESULT.PROCEDURENAME := 'spSWIFTUploadJobWrapper';
                      TRESULT.ERRORNUMBER   := 20054;
                      TMSGSTATUS            := 'E';
                  END;
                ELSE
                  TFUNDCOUNT := TFUNDCOUNT + 1;
                END IF;

                IF TAMCID IS NOT NULL THEN
                  BEGIN
                    SELECT  /*+ result_cache */ ELECTRONICDEALFLAG
                      INTO TELECTRONICDEALFLAG
                      FROM ENTITYBASETBL
                     WHERE ((ENTITYID = TAMCID AND ENTITYTYPE = 'M'))
                           AND ONCE_AUTH = 'Y'
                           AND RECORD_STAT = 'O';
                  EXCEPTION
                    WHEN OTHERS THEN
                      TELECTRONICDEALFLAG := 'N';
                  END;
                  DBG('tELECTRONICDEALFLAG ' || TELECTRONICDEALFLAG);
                  IF TELECTRONICDEALFLAG = 'N' THEN
                    DBG('E-Dealing is not allowed for the selected entity');
                    TREPAIR_REASON        := 'NALO';
                    TRESULT.ERRORCODE     := 'E-EDEALNA';
                    TRESULT.TABLENAME     := 'Entitybasetbl';
                    TRESULT.DESCRIPTION   := 'Edealing is not allowed.';
                    TRESULT.PROCEDURENAME := 'spSWIFTUploadJobWrapper';
                    TRESULT.ERRORNUMBER   := 20054;
                    TMSGSTATUS            := 'E';
                    TNALOCOUNT            := TNALOCOUNT + 1;
                  END IF;
                
                  BEGIN
                    SELECT  /*+ result_cache */ COUNT(1)
                      INTO TCOUNT
                      FROM SWIFTMESSAGECODETBL A, ENTITYSWIFTMSGMAPTBL B
                     WHERE A.SWIFT_CODE = EACHREC.SWIFT_MSG_TYPE
                           AND B.FCISCODE = A.FCIS_CODE
                           AND ENTITYTYPE = 'M'
                           AND ENTITYID = TAMCID;
                  EXCEPTION
                    WHEN OTHERS THEN
                      --FCIS_14.7.0.0.0$HSBCMINT_Sonar Change  :: Chinmaya:: 14-feb-2024 :: Start
			--NULL;
			Dbg('Error is '||SQLERRM);
		      --FCIS_14.7.0.0.0$HSBCMINT_Sonar Change  :: Chinmaya:: 14-feb-2024 :: End
                  END;

                  IF TCOUNT = 0 THEN
                    DBG('Swift Message Type Not Available.');
                    TREPAIR_REASON        := 'NALO';
                    TRESULT.ERRORCODE     := 'E-MSGTYPENA';
                    TRESULT.TABLENAME     := 'EntitySwiftMsgTypesTbl';
                    TRESULT.DESCRIPTION   := 'Swift Message Type Not allowed for the AMC.';
                    TRESULT.PROCEDURENAME := 'spSWIFTUploadJobWrapper';
                    TRESULT.ERRORNUMBER   := 20054;
                    TMSGSTATUS            := 'E';
                  END IF;
                END IF;
				
					IF TLEGALENTITY IS NOT NULL THEN
					  BEGIN
						SELECT  /*+ result_cache */ ELECTRONICDEALFLAG
						  INTO TELECTRONICDEALFLAG
						  FROM ENTITYBASETBL
						 WHERE ((ENTITYID = TLEGALENTITY AND ENTITYTYPE = 'G'))
							   AND ONCE_AUTH = 'Y'
							   AND RECORD_STAT = 'O';
					  EXCEPTION
						WHEN OTHERS THEN
						  TELECTRONICDEALFLAG := 'N';
					  END;
					  DBG('tELECTRONICDEALFLAG ' || TELECTRONICDEALFLAG);
					  IF TELECTRONICDEALFLAG = 'N' THEN
						DBG('E-Dealing is not allowed for the selected legal entity');
						TREPAIR_REASON        := 'NALO';
						TRESULT.ERRORCODE     := 'E-EDEALNA';
						TRESULT.TABLENAME     := 'Entitybasetbl';
						TRESULT.DESCRIPTION   := 'Edealing is not allowed.';
						TRESULT.PROCEDURENAME := 'spSWIFTUploadJobWrapper';
						TRESULT.ERRORNUMBER   := 20054;
						TMSGSTATUS            := 'E';
						TNALOCOUNT            := TNALOCOUNT + 1;
					  END IF;
					END IF;
				
              END LOOP;
              DBG('NALO Count : ' || TNALOCOUNT);
            IF NOT TMSGTYPE IN ('TSR','TIS') THEN 
              IF TNALOCOUNT = TABFUNDISIN.COUNT THEN
                RAISE MESSAGE_REJECTION;
              END IF;
              

              
              DBG('tMsgStatus : ' || TMSGSTATUS);
              DBG('Fund Count : ' || TFUNDCOUNT);
              IF TFUNDCOUNT <> 0 THEN
                DBG('Please Proceed');
              ELSE
                IF TFROMENTITYTYPE IS NULL
                   OR TFROMENTITYID IS NULL
                   OR TMSGSTATUS = 'E' THEN
                  RAISE MESSAGE_REJECTION;
                END IF;
              END IF;
            END IF;
            END IF;
          EXCEPTION
            WHEN MESSAGE_REJECTION THEN
              SELECT  /*+ result_cache */ B.MSG_REFERENCE_CODE, A.SWIFT_CODE
                INTO TMSGREFCODE, TMSGSWCODE
                FROM SWIFTMESSAGECODETBL A, SWIFTMAINTENANCETBL B
               WHERE B.MSGCODE = 'SMR'
                     AND B.MSGCODE = A.FCIS_CODE
                     AND ONCE_AUTH = 'Y'
                     AND RECORD_STAT = 'O';

              TNODELIST := XMLDOM.GETELEMENTSBYTAGNAME(TXMLDOC, 'MsgId');
              IF XMLDOM.GETLENGTH(TNODELIST) > 0 THEN
                TNODE      := XMLDOM.ITEM(TNODELIST, 0);
                TNODE      := XMLDOM.GETFIRSTCHILD(TNODE);
                TMASTERREF := XMLDOM.GETNODEVALUE(XMLDOM.GETFIRSTCHILD(TNODE));
                DBG('tMasterRef : ' || TMASTERREF);
              ELSE
                TMASTERREF := NULL;
              END IF;

              IF TREPAIR_REASON = 'NALO' THEN
                PKGSWIFTTXNOUTGOING.SPSECURITIESMSGRJCTN(TKEYSTRING,
                                                         IPMODULEID,
                                                         'SMR',
                                                         TMSGREFCODE,
                                                         TMASTERREF,
                                                         'XXX',
                                                         EACHREC.SWIFT_MSG_TYPE,
                                                         '',
                                                         '',
                                                         TFROMENTITYTYPE,
                                                         TFROMENTITYID,
                                                         IPUSERID,
                                                         EACHREC.SENDER);
              ELSIF TREPAIR_REASON = 'REFE' THEN
                PKGSWIFTTXNOUTGOING.SPSECURITIESMSGRJCTN(TKEYSTRING,
                                                         IPMODULEID,
                                                         'SMR',
                                                         TMSGREFCODE,
                                                         TMASTERREF,
                                                         TMSGTYPE,
                                                         EACHREC.SWIFT_MSG_TYPE,
                                                         TPREVREF,
                                                         TPREVREFSWCODE,
                                                         TFROMENTITYTYPE,
                                                         TFROMENTITYID,
                                                         IPUSERID,
                                                         EACHREC.SENDER);
              END IF;

              UPDATE MSTB_DLY_MSG_IN
                 SET MSG_STATUS           = 'E',
                     REPAIR_REASON        = TREPAIR_REASON,
                     REPAIR_REASON_PARAMS = TRESULT.DESCRIPTION
               WHERE DCN = EACHREC.DCN
                     AND AUTH_STAT = 'A';

              TRESULT.ERRORCODE   := 'I-SUCCESS';
              TRESULT.DESCRIPTION := 'Successfully Processed';
              RAISE INVALID_SMR;
          END;
          

          SELECT  /*+ result_cache */ PARAMTEXT
            INTO TXSDREPOSITORY
            FROM PARAMSTBL
           WHERE PARAMCODE = 'SWIFTFORMAT'
                 AND PARAMVALUE = 'XSDREPOSITORY'
                 AND
                 PARAMLANGUAGE = (SELECT LANGUAGECODE
                                    FROM LANGSUPPORTTBL
                                   WHERE DEFAULTLANG = 1);
          DBG('tXSDRepository' || TXSDREPOSITORY);

          SELECT  /*+ result_cache */ PARAMTEXT
            INTO TVALIDATE
            FROM PARAMSTBL
           WHERE PARAMCODE = 'SWIFTFORMAT'
                 AND PARAMVALUE = 'VALIDATE'
                 AND
                 PARAMLANGUAGE = (SELECT LANGUAGECODE
                                    FROM LANGSUPPORTTBL
                                   WHERE DEFAULTLANG = 1);
          DBG('tValidate' || TVALIDATE);
        
          DBG('txsdname' || TXSDNAME);

          TPATH := TXSDREPOSITORY || '/' || TXSDNAME;

          DBG('tpath : ' || TPATH);

          IF TVALIDATE = '1' THEN
            BEGIN
              XMLVALDOC := XMLTYPE.CREATEXML(EACHREC.FORMATTEDMSG, TPATH);
              IF XMLVALDOC.ISSCHEMAVALID = 1 THEN
                DBG('valid xml schema');
              ELSE
                DBG('INVALID XML');
                TRESULT.ERRORCODE   := 'I-FAIL';
                TRESULT.DESCRIPTION := 'Invalid XML';
                TRESULT.ERRORNUMBER := 20054;
                RAISE INVALID_MSG;
              END IF;
            EXCEPTION
              WHEN INVALID_MSG THEN
                RAISE INVALID_MSG;
              WHEN OTHERS THEN
                TRESULT.ERRORCODE   := 'I-FAIL';
                TRESULT.DESCRIPTION := SUBSTR(SQLERRM, 1, 255);
                TRESULT.ERRORNUMBER := 20054;
                RAISE INVALID_MSG;
            END;
          END IF;

          

          DBG('step 8 : ' || TMSGTYPE);

          
          
          
          
          
          
          
          
          
          
          
          
          
          
          
          IF TMSGTYPE IN ('SBO','SMO','RBO','RMO','SWC','OTI','OTO','TIC','TOC','TRF') THEN
            
            
            
            
                                                   
                                                   
                                                   
                                                   
                                                   
                                                   
                                                   
                                                   
                                                   
                                                   
                                                   
                                                   
                                                   
                                                   
                BEGIN
                    LVCNT := LVMSTBMSGIN.COUNT+1;
                    DBG('lvcnt  '||LVCNT);
                    LVMSTBMSGIN(LVCNT).KEYSTRING            := NULL;
                    LVMSTBMSGIN(LVCNT).APPDATE              := TAPPDATE;
                    LVMSTBMSGIN(LVCNT).LOGDATE              := SYSDATE;

                    
		    DBG('tModuleID : '||TMODULEID);
                    DBG('ipModuleID : '||IPMODULEID);
                    DBG('lvtxnagent : '||LVTXNAGENT);
                    
                    IF LVTXNAGENT <> 0 THEN
                       LVMSTBMSGIN(LVCNT).MODULEID           := TMODULEID;
                    ELSE
		    
                    LVMSTBMSGIN(LVCNT).MODULEID             := IPMODULEID;
		    
                    END IF;
                    
                    LVMSTBMSGIN(LVCNT).USERID               := IPUSERID;
                    LVMSTBMSGIN(LVCNT).DCN                  := EACHREC.DCN;
                    LVMSTBMSGIN(LVCNT).REFERENCE_NO         := EACHREC.REFERENCE_NO;
                    LVMSTBMSGIN(LVCNT).SENDER               := EACHREC.SENDER;
                    LVMSTBMSGIN(LVCNT).SWIFT_MSG_TYPE       := EACHREC.SWIFT_MSG_TYPE;
                    LVMSTBMSGIN(LVCNT).RECEIVER             := EACHREC.RECEIVER;
                    LVMSTBMSGIN(LVCNT).FORMATTEDMSG         := EACHREC.FORMATTEDMSG;
                    LVMSTBMSGIN(LVCNT).FROMENTITYTYPE       := TFROMENTITYTYPE;
                    LVMSTBMSGIN(LVCNT).FROMENTITYID         := TFROMENTITYID;
                    LVMSTBMSGIN(LVCNT).MAPPEDENTITYTYPE     := TMAPPEDENTITYTYPE;
                    LVMSTBMSGIN(LVCNT).MAPPEDENTITYID       := TMAPPEDENTITYID;
                    LVMSTBMSGIN(LVCNT).COMMUNICATIONMODE    := TCOMMUNICATIONMODE;
                    DBG('lvmstbmsgin count  '||LVMSTBMSGIN.COUNT);
                EXCEPTION
                WHEN OTHERS THEN
                DBG('error '||DBMS_UTILITY.FORMAT_ERROR_BACKTRACE);
                END ;

            
            
            
            
            
            
            
            
            
            
            
            
            
            
          ELSIF TMSGTYPE IN ('RCN', 'BCN', 'RCO', 'SCO', 'SCM') THEN
            PKGSWIFTTXNUPLOAD.SPCONFIRMTRANSACTIONS(TKEYSTRING,
                                                    EACHREC.SWIFT_MSG_TYPE,
                                                    TXMLDOC,
                                                    EACHREC.SENDER,
                                                    EACHREC.RECEIVER
                                                    );

            
            
            
            
          ELSIF TMSGTYPE IN ('BOC', 'RCL', 'RMC', 'SMC', 'SCA') THEN

            PKGSWIFTTXNUPLOAD.SPCANCELTRANSACTIONS(TKEYSTRING,
                                                   TAPPDATE,
                                                   IPMODULEID,
                                                   EACHREC.REFERENCE_NO,
                                                   EACHREC.SWIFT_MSG_TYPE,
                                                   EACHREC.SENDER,
                                                   EACHREC.RECEIVER,
                                                   TXMLDOC,
                                                   TFROMENTITYTYPE,
                                                   TFROMENTITYID,
                                                   TMAPPEDENTITYTYPE,
                                                   TMAPPEDENTITYID,
                                                   TCOMMUNICATIONMODE
                                                   
                                                   );
            
            
            
          ELSIF TMSGTYPE IN ('OCS', 'OIS', 'OSR','TSR','TIS') THEN
          
            
                                           
                                           
                                           
                                           
                                           
                                           
                                           
                                           
                                           
                                           
                                           
                                           
                 BEGIN
                    LVOSRCNT := LVMSTBOSRMSGIN.COUNT+1;
                    DBG('lvosrcnt  '||LVOSRCNT);
                    LVMSTBOSRMSGIN(LVOSRCNT).KEYSTRING            := NULL;
                    LVMSTBOSRMSGIN(LVOSRCNT).APPDATE              := TAPPDATE;
                    LVMSTBOSRMSGIN(LVOSRCNT).LOGDATE              := SYSDATE;
                    LVMSTBOSRMSGIN(LVOSRCNT).MODULEID             := IPMODULEID;
                    LVMSTBOSRMSGIN(LVOSRCNT).USERID               := IPUSERID;
                    LVMSTBOSRMSGIN(LVOSRCNT).DCN                  := EACHREC.DCN;
                    LVMSTBOSRMSGIN(LVOSRCNT).REFERENCE_NO         := EACHREC.REFERENCE_NO;
                    LVMSTBOSRMSGIN(LVOSRCNT).SENDER               := EACHREC.SENDER;
                    LVMSTBOSRMSGIN(LVOSRCNT).SWIFT_MSG_TYPE       := EACHREC.SWIFT_MSG_TYPE;
                    LVMSTBOSRMSGIN(LVOSRCNT).RECEIVER             := EACHREC.RECEIVER;
                    LVMSTBOSRMSGIN(LVOSRCNT).FORMATTEDMSG         := EACHREC.FORMATTEDMSG;
                    LVMSTBOSRMSGIN(LVOSRCNT).FROMENTITYTYPE       := TFROMENTITYTYPE;
                    LVMSTBOSRMSGIN(LVOSRCNT).FROMENTITYID         := TFROMENTITYID;
                    LVMSTBOSRMSGIN(LVOSRCNT).MAPPEDENTITYTYPE     := TMAPPEDENTITYTYPE;
                    LVMSTBOSRMSGIN(LVOSRCNT).MAPPEDENTITYID       := TMAPPEDENTITYID;
                    LVMSTBOSRMSGIN(LVOSRCNT).COMMUNICATIONMODE    := TCOMMUNICATIONMODE;
                    DBG('lvmstbosrmsgin count  '||LVMSTBOSRMSGIN.COUNT);
                EXCEPTION
                WHEN OTHERS THEN
                DBG('error '||DBMS_UTILITY.FORMAT_ERROR_BACKTRACE);
                END ;
          
            
          ELSIF TMSGTYPE IN ('SMR') THEN
            PKGSWIFTTXNUPLOAD.SPREJECTTRANSACTIONS(TKEYSTRING,
                                                   TAPPDATE,
                                                   IPMODULEID,
                                                   EACHREC.REFERENCE_NO,
                                                   EACHREC.SWIFT_MSG_TYPE,
                                                   EACHREC.SENDER,
                                                   EACHREC.RECEIVER,
                                                   TXMLDOC);
            

            
          ELSIF TMSGTYPE = 'OCO' THEN
            PKGSWIFTTXNUPLOAD.SPCONFIRMSTATUSUPLOAD(TKEYSTRING,
                                                    EACHREC.SWIFT_MSG_TYPE,
                                                    TXMLDOC,
                                                    IPMODULEID);
            
	
	
         
           ELSIF TMSGTYPE IN ('AOI','AMI','GAC','RAS') THEN
		   
                 BEGIN
                    LVUHCNT := LVMSTBUHMSGIN.COUNT+1;
                    DBG('lvUHcnt  '||LVUHCNT);
                    LVMSTBUHMSGIN(LVUHCNT).KEYSTRING            := NULL;
                    LVMSTBUHMSGIN(LVUHCNT).APPDATE              := TAPPDATE;
                    LVMSTBUHMSGIN(LVUHCNT).LOGDATE              := SYSDATE;
					
					DBG('moduleid check in sp tmodu-->'||TMODULEID||'ipmoduleid'||IPMODULEID);
                    
					LVMSTBUHMSGIN(LVUHCNT).MODULEID             := TMODULEID;
					
                    LVMSTBUHMSGIN(LVUHCNT).USERID               := IPUSERID;
                    LVMSTBUHMSGIN(LVUHCNT).DCN                  := EACHREC.DCN;
                    LVMSTBUHMSGIN(LVUHCNT).REFERENCE_NO         := EACHREC.REFERENCE_NO;
                    LVMSTBUHMSGIN(LVUHCNT).SENDER               := EACHREC.SENDER;
                    LVMSTBUHMSGIN(LVUHCNT).SWIFT_MSG_TYPE       := EACHREC.SWIFT_MSG_TYPE;
                    LVMSTBUHMSGIN(LVUHCNT).RECEIVER             := EACHREC.RECEIVER;
                    LVMSTBUHMSGIN(LVUHCNT).FORMATTEDMSG         := EACHREC.FORMATTEDMSG;
                    LVMSTBUHMSGIN(LVUHCNT).FROMENTITYTYPE       := TFROMENTITYTYPE;
                    LVMSTBUHMSGIN(LVUHCNT).FROMENTITYID         := TFROMENTITYID;
                    LVMSTBUHMSGIN(LVUHCNT).MAPPEDENTITYTYPE     := TMAPPEDENTITYTYPE;
                    LVMSTBUHMSGIN(LVUHCNT).MAPPEDENTITYID       := TMAPPEDENTITYID;
                    LVMSTBUHMSGIN(LVUHCNT).COMMUNICATIONMODE    := TCOMMUNICATIONMODE;
                    DBG('lvmstbUHmsgin count  '||LVMSTBUHMSGIN.COUNT);
                EXCEPTION
                WHEN OTHERS THEN
                DBG('error '||DBMS_UTILITY.FORMAT_ERROR_BACKTRACE);
                END ;
	        
          
          ELSIF TMSGTYPE = 'OCR' THEN 
            DBG('Inside Message type OCR..');
            PKGSWIFTTXNUPLOAD.SPREQFORORDERCONFIRMSTATUSREPUPLOAD(TKEYSTRING,
                                                                EACHREC.SWIFT_MSG_TYPE,
                                                                TXMLDOC,
                                                                IPMODULEID);          
          
          ELSE
            DBG('Invalid Swift_msg_type');
            TRESULT.ERRORCODE   := 'I-FAIL';
            TRESULT.DESCRIPTION := 'Invalid Swift Msg Type';
            TRESULT.ERRORNUMBER := 20054;
            RAISE INVALID_MSG;
          END IF;
        
		
		IF TMSGTYPE NOT IN ('SBO','SMO','RBO','RMO','SWC','OTI','OTO','TIC','TOC','TSR','OCS', 'OIS', 'OSR','OCR') THEN
		
          BEGIN
            SELECT *
              INTO TRESULT
              FROM SPRESULTTBL
             WHERE KEYSTRING = TKEYSTRING;
          EXCEPTION
            WHEN NO_DATA_FOUND THEN
              TRESULT.ERRORCODE := 'I-FAIL';
          END;
          
            END IF;  
        EXCEPTION
          
          WHEN INVALID_SMR THEN
            TMSGSTATUS := 'E';
            
          WHEN INVALID_MSG THEN
		  DBG('IS IT COMING FROM HERE');
            TMSGSTATUS := 'S';
          WHEN OTHERS THEN
            DBG('In when Others:' || SUBSTR(SQLERRM, 1, 240));
            DBG(DBMS_UTILITY.FORMAT_ERROR_BACKTRACE);
            TRESULT.ERRORCODE   := 'I-FAIL';
            TRESULT.DESCRIPTION := SUBSTR(SQLERRM, 1, 255);
            TRESULT.ERRORNUMBER := 20054;
            TMSGSTATUS          := 'S';
        END;
      END IF;
      
      IF NVL(TMSGSTATUS, '~') != 'E' THEN
        
        UPDATE MSTB_DLY_MSG_IN
           SET MSG_STATUS = TMSGSTATUS
         WHERE DCN = EACHREC.DCN
               AND AUTH_STAT = 'A';
      END IF; 

      
      
            IF TMSGTYPE IN ('SBO','SMO','RBO','RMO','SWC','OTI','OTO','TIC','TOC') THEN
              DBG('1 mstb_dly_msg_in count for this job run '||LVMSTBMSGIN.COUNT);
                IF LVMSTBMSGIN.COUNT = 100 THEN
                    TKEYSTRING := SFGENKEYSTRING();
                    DBG('calling PkgSwiftTxnUpload.spinsertmsgjobtbl '||TKEYSTRING);
                    PKGSWIFTTXNUPLOAD.SPINSERTMSGJOBTBL(TKEYSTRING,TAPPDATE, IPMODULEID, IPUSERID, LVMSTBMSGIN);
                    LVMSTBMSGIN := LVMSTBMSGINDMY; 
                    LVCNT := 0;
                    PKGSWIFTTXNUPLOAD.SPUPLOADTRANSACTIONSJOB(TKEYSTRING,TAPPDATE, IPMODULEID, IPUSERID);
                END IF;
            END IF;
            IF TMSGTYPE IN ('OCS', 'OIS', 'OSR','TSR','TIS') THEN   
              DBG('2 lvmstbosrmsgin  mstb_dly_msg_in count for this job run '||LVMSTBOSRMSGIN.COUNT);
                IF LVMSTBOSRMSGIN.COUNT = 100 THEN
                    TKEYSTRING := SFGENKEYSTRING();
                    DBG('calling PkgSwiftTxnUpload.spinsertmsgjobtbl '||TKEYSTRING);
                    PKGSWIFTTXNUPLOAD.SPINSERTMSGJOBTBL(TKEYSTRING,TAPPDATE, IPMODULEID, IPUSERID, LVMSTBOSRMSGIN);
                    LVMSTBOSRMSGIN := LVMSTBOSRMSGINDMY; 
                    LVOSRCNT := 0;
                    PKGSWIFTTXNUPLOAD.SPUPLOADOSRJOB(TKEYSTRING,TAPPDATE, IPMODULEID, IPUSERID);
                END IF;
            END IF;


           
		    IF TMSGTYPE IN ('AOI','AMI','GAC','RAS') THEN

              DBG('3 lvmstbUHmsgin  mstb_dly_msg_in count for this job run '||LVMSTBUHMSGIN.COUNT);
                IF LVMSTBUHMSGIN.COUNT = 100 THEN
                    TKEYSTRING := SFGENKEYSTRING();
                    DBG('calling PkgSwiftTxnUpload.spinsertmsgjobtbl '||TKEYSTRING||'module id before spinsert'||TMODULEID);
                    PKGSWIFTUHUPLOAD.SPINSERTMSGJOBTBL(TKEYSTRING,TAPPDATE, IPMODULEID, IPUSERID, LVMSTBUHMSGIN);
                    LVMSTBUHMSGIN := LVMSTBUHMSGINDMY;
                    LVUHCNT := 0;
                    PKGSWIFTUHUPLOAD.SPUPLOADUHJOB(TKEYSTRING,TAPPDATE, IPMODULEID, IPUSERID);
                END IF;
            END IF;

      
      SPINSERTRESULTTBL(TRESULT.ERRORCODE,
                        TKEYSTRING,
                        TRESULT.DESCRIPTION,
                        'spSWIFTUploadJobWrapper',
                        EACHREC.DCN,
                        20058);
      EXCEPTION  
       WHEN OTHERS THEN 
       DBG('Loop exception '||DBMS_UTILITY.FORMAT_ERROR_BACKTRACE);  

      END;  
      COMMIT;
    END LOOP;
    
    END IF; 
    DBG('4 mstb_dly_msg_in count for this job run '||LVMSTBMSGIN.COUNT);
    
    
		DBG('5 mstb_dly_msg_in count for this job run '||LVMSTBUHMSGIN.COUNT);
		IF (LVMSTBMSGIN.COUNT = 0 AND  LVMSTBOSRMSGIN.COUNT = 0 AND LVMSTBUHMSGIN.COUNT = 0) THEN
    
     EXIT;
    END IF;
    IF LVMSTBMSGIN.COUNT > 0 THEN
     TKEYSTRING := SFGENKEYSTRING();
     DBG('calling PkgSwiftTxnUpload.spinsertmsgjobtbl '||TKEYSTRING);
     PKGSWIFTTXNUPLOAD.SPINSERTMSGJOBTBL(TKEYSTRING,TAPPDATE, IPMODULEID, IPUSERID, LVMSTBMSGIN);
     LVMSTBMSGIN := LVMSTBMSGINDMY;
     PKGSWIFTTXNUPLOAD.SPUPLOADTRANSACTIONSJOB(TKEYSTRING,TAPPDATE, IPMODULEID, IPUSERID);
     ELSE
     NULL;
     END IF;
              DBG('6 lvmstbosrmsgin  mstb_dly_msg_in count for this job run '||LVMSTBOSRMSGIN.COUNT);
                IF LVMSTBOSRMSGIN.COUNT > 0 THEN
                    TKEYSTRING := SFGENKEYSTRING();
                    DBG('calling PkgSwiftTxnUpload.spinsertmsgjobtbl '||TKEYSTRING);
                    PKGSWIFTTXNUPLOAD.SPINSERTMSGJOBTBL(TKEYSTRING,TAPPDATE, IPMODULEID, IPUSERID, LVMSTBOSRMSGIN);
                    LVMSTBOSRMSGIN := LVMSTBOSRMSGINDMY; 
                    LVOSRCNT := 0;
                    PKGSWIFTTXNUPLOAD.SPUPLOADOSRJOB(TKEYSTRING,TAPPDATE, IPMODULEID, IPUSERID);
                ELSE
                  NULL;
                END IF;

                DBG('7 lvmstbUHmsgin  mstb_dly_msg_in count for this job run '||LVMSTBUHMSGIN.COUNT);
                IF LVMSTBUHMSGIN.COUNT > 0 THEN
                    TKEYSTRING := SFGENKEYSTRING();
                    DBG('calling PkgSwiftTxnUpload.spinsertmsgjobtbl '||TKEYSTRING);
                    PKGSWIFTUHUPLOAD.SPINSERTMSGJOBTBL(TKEYSTRING,TAPPDATE, IPMODULEID, IPUSERID, LVMSTBUHMSGIN);
                    LVMSTBUHMSGIN := LVMSTBUHMSGINDMY;
                    LVUHCNT := 0;
                    PKGSWIFTUHUPLOAD.SPUPLOADUHJOB(TKEYSTRING,TAPPDATE, IPMODULEID, IPUSERID);
                ELSE
                  NULL;
                END IF;

  COMMIT;
  END LOOP;
    
    
  ELSIF IPMSGINOUT = 'O' THEN
				DBG('-------------------OUTGOING-------------------');
    
    
    FOR EACHREC IN C_OUTRECORDS LOOP
      TMSGOUTREC := EACHREC;
      
      IF PKGSWIFTOUTMSG.SFGENERATESWIFTMSG(TMSGOUTREC, IPMODULEID) THEN
        TERRORCODE := 'I-SUCCESS';
        TERRORMSG  := 'sfgenerateswiftmsg Successfull';
      ELSE
        INSERT INTO MSTB_DLY_MSG_OUT
          (BRANCH,
           DCN,
           REFERENCE_NO,
           RECEIVER,
           SWIFT_MSG_TYPE,
           PRIORITY,
           NAME,
           ADDRESS1,
           ADDRESS2,
           ADDRESS3,
           ADDRESS4,
           LOCATION,
           MSG_STATUS,
           BRANCH_DATE,
           AUTH_STAT,
           MAKER_ID,
           MAKER_DT_STAMP,
           MESSAGE,
		   MODULEID,
           REPAIR_REASON,
           RUNNING_NO)
        VALUES
          (EACHREC.BRANCH,
           EACHREC.DCN,
           EACHREC.REFERENCE_NO,
           EACHREC.RECEIVER,
           EACHREC.SWIFT_MSG_TYPE,
           EACHREC.PRIORITY,
           EACHREC.NAME,
           EACHREC.ADDRESS1,
           EACHREC.ADDRESS2,
           EACHREC.ADDRESS3,
           EACHREC.ADDRESS4,
           EACHREC.LOCATION,
           'R',
           EACHREC.BRANCH_DATE,
           'U',
           'SYSTEM',
           FN_MNTSTAMP,
           EACHREC.MESSAGE,
		   PKGGLOBAL.MODULEID,
           TMSGOUTREC.REPAIR_REASON,
           TMSGOUTREC.RUNNING_NO);
        TERRORCODE := TMSGOUTREC.REPAIR_REASON;
        TERRORMSG  := 'sfgenerateswiftmsg Failed ' || TERRORCODE;
      END IF;

      DBG('EachRec.DCN Status = ' || TERRORCODE || ' -- ' || TERRORMSG);
      SPINSERTRESULTTBL(TERRORCODE,
                        '',
                        TERRORMSG,
                        'spSWIFTUploadJobWrapper',
                        EACHREC.DCN,
                        200058);
      COMMIT;
    END LOOP;
    

    
    
    







    
    
    PKGSWIFTOUTGOINGWRAPPER.SPINITIALIZE();
    TRUNOUTGOING := FALSE; 
    FOR REC_EVENTS IN C_OUTEVENTS LOOP
      DBG('Event code : ' || REC_EVENTS.EVENTCODE);
		DBG('PKGGlobal.GTAEnabled..'||PKGGLOBAL.GTAENABLED);
      
		IF PKGGLOBAL.GTAENABLED <> 0 THEN
			IF (REC_EVENTS.EVENTCODE ='BE00007' OR SUBSTR(REC_EVENTS.EVENTCODE,1,4) = 'BEME') THEN
				IF INSTR(REC_EVENTS.EVENTCODE,'BEME_') <> 0 THEN
					TSEGMENTID := SUBSTR(REC_EVENTS.EVENTCODE,6);
				ELSE
					TSEGMENTID :='FMG';
				END IF;
				BEGIN
					SELECT MAX(LOGDATE)
					INTO PKGLASTMINEODTIME
					FROM EODSEGLOGTBL
					WHERE UPPER(LOGMESSAGE) LIKE
						UPPER('%I-MiniEODOver#Activity Completed%')
						AND LOGAPPLDATE = TAPPDATE
						AND SEGMENTID = TSEGMENTID;
				EXCEPTION
				WHEN OTHERS THEN
					DBG('Exception Handled');
					PKGLASTMINEODTIME :=TAPPDATE;
				END;
			ELSE
				PKGLASTMINEODTIME :=TAPPDATE;
			END IF;
		ELSE
			IF REC_EVENTS.EVENTCODE ='BE00007' THEN
				BEGIN
					SELECT MAX(LOGDATE)
					INTO PKGLASTMINEODTIME
					FROM EODLOGTBL
					WHERE UPPER(LOGMESSAGE) LIKE
					UPPER('%I-MiniEODOver#Activity Completed%')
					AND LOGAPPLDATE = TAPPDATE;
				EXCEPTION
				WHEN OTHERS THEN
					PKGLASTMINEODTIME :=TAPPDATE;
				END;
			ELSE
				PKGLASTMINEODTIME := TAPPDATE;
			END IF;

		END IF;
		

      FOR REC_MSGS IN C_MSGEVENTS(REC_EVENTS.EVENTCODE) LOOP
        DBG('Inside msg loop');
        UPDATE SWIFTMAINTENANCETBL
        
		   
		   SET LASTRUNDATE=
		   





			PKGLASTMINEODTIME
		   
        
         WHERE TRIGGER_METHOD = 'E'
              
               AND NVL(LASTRUNDATE, TO_DATE('31-DEC-1899', 'DD-MON-YYYY')) <= 
               
               





                PKGLASTMINEODTIME
              
               AND EVENTCODE = REC_EVENTS.EVENTCODE
               AND MSG_REFERENCE_CODE = REC_MSGS.MSG_REFERENCE_CODE
               AND MSGTYPE = 'OUT'
               AND ONCE_AUTH = 'Y'
               AND RECORD_STAT = 'O';

        DBG('Calling spSetMessageRef : ' || REC_MSGS.MSG_REFERENCE_CODE || '~' ||
            REC_MSGS.MSGCODE);
        PKGSWIFTOUTGOINGWRAPPER.SPSETMESSAGEREF(REC_MSGS.MSG_REFERENCE_CODE,
                                                REC_MSGS.MSGCODE);
        TRUNOUTGOING := TRUE; 
      END LOOP;

      
      IF REC_EVENTS.EVENTCODE = 'BEAUTOOUT' THEN
         FOR REC_MSGS IN C_MSGOUTEVENTS(REC_EVENTS.EVENTCODE) LOOP
               PKGSWIFTOUTGOINGWRAPPER.SPSETMESSAGEREF(REC_MSGS.MSG_REFERENCE_CODE,
                                                        REC_MSGS.MSGCODE);
                TRUNOUTGOING := TRUE; 
         END LOOP;
      END IF;
      

DBG('Event code AT END OF LOOP: ' || REC_EVENTS.EVENTCODE);
    END LOOP;
    
    FOR REC_MSGS IN C_TIMEBASEDEVENT LOOP
      DBG('Inside the time based trigger' || REC_MSGS.NEXTRUNDATETIME ||
          REC_MSGS.FREQUENCY || REC_MSGS.DAY);
      IF REC_MSGS.FREQUENCY <> 'S' THEN

        TDAY := REC_MSGS.DAY;

        IF REC_MSGS.FREQUENCY = 'D' THEN
          TNEXTRUNDATETIME := REC_MSGS.NEXTRUNDATETIME + 1;
        ELSE
          SPGETDATEFORFREQUENCY(REC_MSGS.ACTUALRUNDATETIME,
                                REC_MSGS.FREQUENCY,
                                TDAY,
                                'S',
                                NULL,
                                IPMODULEID,
                                TNEXTRUNDATETIME,
                                TNEXTRUNSTARTPERIOD,
                                TNEXTRUNENDPERIOD,
                                OPERRORCODE,
                                OPERRORDESC,
                                OPERRORNUMBER,
                                'SW');
        END IF;
        TACTUALRUNDATETIME := TNEXTRUNDATETIME;
        DBG('tActualRunDateTime' || TACTUALRUNDATETIME);
        DBG('tNextRunDateTime' || TNEXTRUNDATETIME);

			IF SFFMGISHOLIDAY(TO_CHAR(TNEXTRUNDATETIME, 'DD-MON-YYYY'),'SYSTEM','S') THEN
        IF REC_MSGS.HOLIDAYRULE ='P' THEN
            SPFMGGETPREVWORKDATE(TNEXTRUNDATETIME,1,TNEXTRUNDATETIME,OPERRORCODE,OPERRORDESC,IPMODULEID,'SYSTEM','S');
        ELSE
            SPFMGGETNEXTWORKDATE(TNEXTRUNDATETIME,1,TNEXTRUNDATETIME,OPERRORCODE,OPERRORDESC,IPMODULEID,'SYSTEM','S');
        END IF;
      END IF;

        SELECT TO_DATE(TO_CHAR(TO_DATE(TNEXTRUNDATETIME), 'dd-mon-yyyy') || ' ' ||
                       REC_MSGS.TIME,
                       'dd-mon-yyyy hh24:mi')
          INTO TNEXTRUNDATETIME
          FROM DUAL;
      END IF;

      DBG('tNextRunDateTime before update' || TNEXTRUNDATETIME);
      DBG('tActualRunDateTime before update' || TACTUALRUNDATETIME);

      UPDATE SWIFTMAINTENANCETBL
         SET LASTRUNDATE       = TAPPDATE,
             NEXTRUNDATETIME   = TNEXTRUNDATETIME,
             ACTUALRUNDATETIME = TACTUALRUNDATETIME
       WHERE TRIGGER_METHOD = 'D'
             AND NVL(LASTRUNDATE, TO_DATE('31-DEC-1899', 'DD-MON-YYYY')) <= 
             TAPPDATE
             AND MSG_REFERENCE_CODE = REC_MSGS.MSG_REFERENCE_CODE
             AND MSGTYPE = 'OUT'
             AND ONCE_AUTH = 'Y'
             AND RECORD_STAT = 'O';
      DBG('no of rows update' || SQL%ROWCOUNT );

      PKGSWIFTOUTGOINGWRAPPER.SPSETMESSAGEREF(REC_MSGS.MSG_REFERENCE_CODE,
                                              REC_MSGS.MSGCODE);
      TRUNOUTGOING := TRUE;

    END LOOP;
    IF TRUNOUTGOING THEN
      
      DBG('Triggering Message');                
                                                
                                                
        PKGSWIFTOUTGOINGWRAPPER.SPTRIGGERMESSAGESWRAPPER(IPMODULEID,
                                                         TAPPDATE,
                                                         'E',
                                                         NULL,
                                                         NULL,
                                                         IPUSERID);  
    
      DBG('THE END');
    END IF; 
    COMMIT;
    
  END IF;

END SPSWIFTUPLOADJOBWRAPPER;
/