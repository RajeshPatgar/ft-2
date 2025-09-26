Create or Replace Procedure spBulkShreClsImpAdhcCon_Custom(ipKeyString In SpResultTbl.keystring%Type,
														   ipAppDate   In Date,
														   ipModuleId  In Unitholdertbl.ModuleID%Type
														  ) 
Is
/*****************************************************************************************
**  PACKAGE Name            : spBulkShreClsImpAdhcCon_Custom
**  Written by              : Raman
**  Date of creation        : 10-Sep-2018
**  File Name               : spBulkShreClsImpAdhcCon_Custom.sql
**  Module                  : AGY
**
**  This source is part of the FLEXCUBE-Investor Services Software System
**  and is copyrighted by i-flex solutions limited.
**  All rights reserved.  No part of this work may be reproduced,
**  stored in a retrieval system, adopted or transmitted in any Form or
**  by any means, electronic, mechanical, photographic, graphic,
**  optic recording or otherwise, translated in any language or
**  computer language, without the prior written permission of
**  i-flex solutions limited.
**
**  i-flex solutions limited.
**  10-11, SDF I, SEEPZ, Andheri (East),
**  MUMBAI - 400 096.
**  INDIA
**
**  Copyright (c) 2006 by
**  i-flex solutions limited.

**	Changed by                :   Raman
**	Change Date               :   10-Sep-2018
**	Change Reason             :   HSBC J2EE Upgrade	

*****************************************************************************************/

	p_utdscadh 				utpks_utdscadh_Main.ty_utdscadh;
	tErrorCode        		BulkShreClsImpSucRecTbl_Custom.ErrorCode%Type;
	tErrorDesc        		BulkShreClsImpSucRecTbl_Custom.ErrorDesc%Type;
	p_status 				Varchar2(255) 	:= 	Null;
	p_multi_trip_id 		Varchar2(255) 	:= 	Null;
	p_err_code 				Varchar2(255) 	:= 	Null;
	p_err_params 			Varchar2(255) 	:= 	Null;
	p_source 				Varchar2(255) 	:= 	'FCC';
	p_request_no 			Varchar2(255) 	:= 	Null;
	p_function_id 			Varchar2(32767) := 	'UTDSCADH';
	p_action_code 			Varchar2(255)   :=  CSPKS_REQ_GLOBAL.p_New;
	p_source_operation 		Varchar2(255)   := 	'UTDSCADH_NEW';
	idx						Pls_Integer;
	jdx 					Pls_Integer;
	kdx						Pls_Integer;
	indx    				Number;
	tGeneratedNum     		ShareClassConvAdhocHdrTbl.ReferenceNumber%Type;
	p_message 			    Varchar2(255 Char) := null;
	STR                  	Varchar2(5 Char);
	tTbl 					STR_TAB;
	tCountSplit             Pls_Integer;
	--FCIS_12.4.0.0.0$HSBCUKTA_R6-Sprint12:: UKTA-7145 : Agent Segement:: Tarun :: 09-Apr-2019 :: Start
	t_intcount				Pls_Integer;
	--FCIS_12.4.0.0.0$HSBCUKTA_R6-Sprint12:: UKTA-7145 : Agent Segement:: Tarun :: 09-Apr-2019 :: End

--- Hearder Info
Cursor c_scadhochdrdtl 
Is
Select *
From BulkShreClsImpAdhHdrTbl_Custom;

--- Detailed Info
Cursor c_scadhocdtl(tSequenceNumber Number)
Is
Select *
From BulkShreClsImpAdhDtlTbl_Custom
     Where SequenceNumber = tSequenceNumber;

--FCIS_12.4.0.0.0$HSBCUKTA_R6-Sprint12:: UKTA-7145 : Agent Segement:: Tarun :: 09-Apr-2019 :: Start
Cursor c_scadhocintermediary(tSequenceNumber Number)
Is
Select *
From BulkShreClsImpAdINTTbl_Custom
     Where SequenceNumber = tSequenceNumber;
--FCIS_12.4.0.0.0$HSBCUKTA_R6-Sprint12:: UKTA-7145 : Agent Segement:: Tarun :: 09-Apr-2019 :: End

---Array Type Declaration
Type typ_scadhochdrdtl Is Table Of c_scadhochdrdtl%RowType Index By Simple_Integer;
tbl_scadhochdrdtl typ_scadhochdrdtl;

Type typ_scadhocdtl Is Table Of c_scadhocdtl%RowType Index By Simple_Integer;
tbl_scadhocdtl typ_scadhocdtl;

--FCIS_12.4.0.0.0$HSBCUKTA_R6-Sprint12:: UKTA-7145 : Agent Segement:: Tarun :: 09-Apr-2019 :: Start
Type ty_scadhocIntermediary Is Table Of c_scadhocintermediary%RowType Index By Simple_Integer;
tbl_scadhocIntermediary ty_scadhocIntermediary;
--FCIS_12.4.0.0.0$HSBCUKTA_R6-Sprint12:: UKTA-7145 :  Agent Segement:: Tarun :: 09-Apr-2019 :: End

Procedure Dbg(p_msg Varchar2) Is
  l_msg Varchar2(32767);
Begin
  l_msg := 'spBulkShreClsImpAdhcCon_Custom ==>' || p_msg;
  Debug.Pr_Debug('UT', l_msg);
End Dbg;

----Insert Sucess and Error Details
Procedure spSuccessErrorlog(idx Number
							,p_err_code In Varchar2
							,p_message In Varchar2
						   )
Is
Begin
	Dbg('******************* Start *************');
	Dbg('*********Inside Sucess and Error Procedure***********');
	Dbg('p_err_code :: '||p_err_code);
	Dbg('p_err_params :: '||p_message);
	jdx := 0;
	
	If tbl_scadhocdtl. Count > 0 Then
		jdx := tbl_scadhocdtl.First;
		While (jdx is Not Null) Loop
		Dbg('jdx :: '||jdx);
			If (p_err_code = 'I-SUCCESS' OR p_err_code = 'ST-SAVE-001' OR p_err_code = 'ST-SAVE-002' OR p_err_code = 'ST-SUMM-001') Then
				Dbg('Inserting Into BulkShreClsImpSucRecTbl_Custom');
				Insert Into BulkShreClsImpSucRecTbl_Custom
				Values
				(
				  ipKeyString
				 ,ipAppDate
				 ,tbl_scadhochdrdtl(idx).SegmentId
				 ,tbl_scadhochdrdtl(idx).ProcessId
				 ,tbl_scadhochdrdtl(jdx).SequenceNumber
				 ,p_err_code
				 ,p_message
				 ,tGeneratedNum
				 ,tbl_scadhochdrdtl(idx).UnitholderId
				 ,tbl_scadhochdrdtl(idx).ConversionDate 	
				 ,tbl_scadhochdrdtl(idx).OrderrecDate 		
				 ,Substr(tbl_scadhochdrdtl(idx).OrderRecTime,1,5)
				 ,tbl_scadhocdtl(jdx).FromFundId
				 ,tbl_scadhocdtl(jdx).ToFundId
				 ,tbl_scadhocdtl(jdx).ConversionUnits
				 ,tbl_scadhocdtl(jdx).FactorOverride
				 ,tbl_scadhocdtl(jdx).TxnCategory	
				 ,tbl_scadhochdrdtl(jdx).AWDRefNo--FCIS_12.4.0.0.0$HSBCUKTA_S10::UKTA-5835::Chandrakanth:: 07-Mar-2019	
				 --FCIS_12.4.0.0.0$HSBCUKTA_R6-Sprint23 :: UKTA-271 :: adding G1units and G2units :: Ayesha :: 16-SEP-2019 :: Starts
				 ,tbl_scadhocdtl(jdx).G1Units
				 ,tbl_scadhocdtl(jdx).G2Units
				 --FCIS_12.4.0.0.0$HSBCUKTA_R6-Sprint23 :: UKTA-271 :: adding G1units and G2units :: Ayesha :: 16-SEP-2019 :: ends
				 --FCIS_HSTA - 1330 ::Conversions - Lot Logic:: Aditya Kapoor :: 02-Mar-2022 starts
				 ,tbl_scadhochdrdtl(jdx).AgingPolicy
				 --FCIS_HSTA - 1330 ::Conversions - Lot Logic:: Aditya Kapoor :: 02-Mar-2022 ends
				);
			Else
				Dbg('Inserting Into BulkShreClsImpErrLogTbl_Custom');
				Insert Into BulkShreClsImpErrLogTbl_Custom
				Values
				(
				  ipKeyString
				 ,ipAppDate
				 ,tbl_scadhochdrdtl(idx).SegmentId
				 ,tbl_scadhochdrdtl(idx).ProcessId
				 ,tbl_scadhochdrdtl(jdx).SequenceNumber
				 ,p_err_code
				 ,p_message
				 ,tbl_scadhochdrdtl(idx).UnitholderId			 
				 ,tbl_scadhochdrdtl(idx).ConversionDate 	
				 ,tbl_scadhochdrdtl(idx).OrderrecDate 		
				 ,Substr(tbl_scadhochdrdtl(idx).OrderRecTime,1,5)
				 ,tbl_scadhocdtl(jdx).FromFundId
				 ,tbl_scadhocdtl(jdx).ToFundId
				 ,tbl_scadhocdtl(jdx).ConversionUnits
				 ,tbl_scadhocdtl(jdx).FactorOverride
				 ,tbl_scadhocdtl(jdx).TxnCategory
				 ,tbl_scadhochdrdtl(jdx).AWDRefNo--FCIS_12.4.0.0.0$HSBCUKTA_S10::UKTA-5835::Chandrakanth:: 07-Mar-2019
				 --FCIS_12.4.0.0.0$HSBCUKTA_R6-Sprint23 :: UKTA-271 :: adding G1units and G2units :: Ayesha :: 16-SEP-2019 :: Starts
				 ,tbl_scadhocdtl(jdx).G1Units
				 ,tbl_scadhocdtl(jdx).G2Units
				 --FCIS_12.4.0.0.0$HSBCUKTA_R6-Sprint23 :: UKTA-271 :: adding G1units and G2units :: Ayesha :: 16-SEP-2019 :: ends
				 --FCIS_HSTA - 1330 ::Conversions - Lot Logic:: Aditya Kapoor :: 02-Mar-2022 starts
				 ,tbl_scadhochdrdtl(jdx).AgingPolicy
				 --FCIS_HSTA - 1330 ::Conversions - Lot Logic:: Aditya Kapoor :: 02-Mar-2022 ends
				);
			End If;
		jdx := tbl_scadhocdtl.Next(jdx);
		End Loop;
	End If;
	Commit;
	Dbg('******************* spSuccessErrorlog :: End *************');
End spSuccessErrorlog;

Function sfFn_Main(l_utdscblk In Out utpks_utdscadh_Main.ty_utdscadh,
				   p_action_code In Varchar2,
				   p_source_operation In Varchar2
				  )
Return Boolean
Is
 p_return Boolean;
Begin
	Dbg('*********spBulkShreClsImpAdhcCon_Custom.sfFn_Main :: Starts*****');
	p_return := True;

    Dbg('Inside sfFn_Main..');

	If utpks_utdscadh_main.Fn_Main( p_source,
									p_source_operation,
									p_function_id,
									p_action_code,
									p_multi_trip_id,
									p_request_no,
									l_utdscblk,
									p_status,
									p_err_code,
									p_err_params
								) Then
        If p_err_code <> 'I-SUCCESS' OR p_err_code <> 'ST-SAVE-001' Then
            Dbg('Main Returned False');
            p_return := False;
        End If;
    End If;
	Dbg('*********spBulkShreClsImpAdhcCon_Custom.sfFn_Main :: Ends*****');
       Return p_return;
Exception
	When Others Then
		Dbg('Failed In Fn_Main Function');
End sfFn_Main;

Begin
  Dbg('**********************************Start**************************************');
  Dbg('Inisde spBulkShreClsImpAdhcCon_Custom..');
  idx := 0;  
  jdx := 0;
  --- Closing Cursor If Opened
  If c_scadhochdrdtl%ISOpen Then
      Close c_scadhochdrdtl;
  End If;
  
  --- Fetching Header Info
  Open c_scadhochdrdtl;
  Fetch c_scadhochdrdtl  Bulk Collect Into tbl_scadhochdrdtl;
  Close c_scadhochdrdtl;
  
  Dbg('tbl_scadhochdrdtl.Count :: '||tbl_scadhochdrdtl.Count);
  If tbl_scadhochdrdtl.Count > 0 Then
	  Dbg('11111');
	  Dbg('*******Befor Header Info While Loop*****');
	  idx := tbl_scadhochdrdtl.First;  
	  While (idx is Not Null) Loop 
		 ----Checking Mode of Action 
		 Dbg('idx :: '||idx);
		 Dbg('going to generate ref no');
		 SPCMNGENTXNNUM('SC',
						 tErrorCode,
						 tErrorDesc,
						 tGeneratedNum,
						 'R',
						 Null);
		 If tErrorCode <> 'I-SUCCESS' Then
			Dbg('Failed While Generating Reference Number');
		 End If;
		 Dbg('Generatedrefno ::' || tGeneratedNum);
			 
		 Dbg('Going To Fill data');
		 Dbg('tbl_scadhochdrdtl(idx).OrderRecTime :: '||Substr(tbl_scadhochdrdtl(idx).OrderRecTime,1,5));
		 p_utdscadh.v_shareclassconvadhochdrtbl.UnitholderId 		:= 		tbl_scadhochdrdtl(idx).UnitholderId;		
		 p_utdscadh.v_shareclassconvadhochdrtbl.ConversionDate 		:= 		tbl_scadhochdrdtl(idx).ConversionDate;		
		 p_utdscadh.v_shareclassconvadhochdrtbl.OrderrecDate 		:= 		tbl_scadhochdrdtl(idx).OrderrecDate;
		 p_utdscadh.v_shareclassconvadhochdrtbl.OrderRecTime 		:= 		Substr(tbl_scadhochdrdtl(idx).OrderRecTime,1,5);
		 p_utdscadh.v_shareclassconvadhochdrtbl.ReferenceNumber 	:= 		tGeneratedNum;
		 --FCIS_12.4.0.0.0$HSBCUKTA_S10::UKTA-5835::Chandrakanth:: 07-Mar-2019 :: Starts
		 p_utdscadh.v_classconadhchdrtbl_custom.UnitholderId 		:= 		tbl_scadhochdrdtl(idx).UnitholderId;
		 p_utdscadh.v_classconadhchdrtbl_custom.AWDREFNO 			:= 		tbl_scadhochdrdtl(idx).AWDRefNo;
		 --FCIS_HSTA - 1330 ::Conversions - Lot Logic:: Aditya Kapoor :: 02-Mar-2022 starts
		 p_utdscadh.v_classconadhchdrtbl_custom.AgingPolicy			:=		tbl_scadhochdrdtl(idx).AgingPolicy;
		 --FCIS_HSTA - 1330 ::Conversions - Lot Logic:: Aditya Kapoor :: 02-Mar-2022 ends
		 p_utdscadh.v_classconadhchdrtbl_custom.ReferenceNumber 	:= 		tGeneratedNum;
		 --FCIS_12.4.0.0.0$HSBCUKTA_S10::UKTA-5835::Chandrakanth:: 07-Mar-2019 :: Ends
		 p_utdscadh.v_classconadhchdrtbl_custom.ReferenceNumber 	:= 		tGeneratedNum;
		
		--- Closing Cursor If Opened
		If c_scadhocdtl%ISOpen Then
		Close c_scadhocdtl;
		End If;
			
		--- Fetching Detailed Info
		Dbg('tbl_scadhochdrdtl(idx).SequenceNumber :: '||tbl_scadhochdrdtl(idx).SequenceNumber);
		Open c_scadhocdtl(tbl_scadhochdrdtl(idx).SequenceNumber);
		Fetch c_scadhocdtl  Bulk Collect Into tbl_scadhocdtl;
		Close c_scadhocdtl;
		 
	   Dbg('tbl_scadhocdtl.count ::'||tbl_scadhocdtl.Count);
	   If tbl_scadhocdtl.Count > 0 Then
			Dbg('22222');
			Dbg('*******Befor Detailed Info While Loop*****');
		   jdx := tbl_scadhocdtl.First;
		   While (jdx is Not Null) Loop
			   Dbg('jdx :: '||jdx);
			   indx :=  p_utdscadh.v_shareclassconvadhocdettbl.Count + 1;
			   p_utdscadh.v_shareclassconvadhocdettbl(indx).FromFundId 					:= 		tbl_scadhocdtl(jdx).FromFundId;
			   p_utdscadh.v_shareclassconvadhocdettbl(indx).ToFundid 					:= 		tbl_scadhocdtl(jdx).ToFundid;
			   p_utdscadh.v_shareclassconvadhocdettbl(indx).ConversionUnits 			:= 		tbl_scadhocdtl(jdx).ConversionUnits;
			   IF tbl_scadhocdtl(jdx).FactorOverride IS Not Null Then
			   p_utdscadh.v_classconadhcdettbl_custom(indx).DerivedConvFactor 			:= 		'1:'||Round(tbl_scadhocdtl(jdx).FactorOverride,8);
			   Else
			   p_utdscadh.v_classconadhcdettbl_custom(indx).DerivedConvFactor 			:= 		tbl_scadhocdtl(jdx).FactorOverride;
			   End If;
			   p_utdscadh.v_classconadhcdettbl_custom(indx).CalledFrom 					:= 		'B';
			   p_utdscadh.v_shareclassconvadhocdettbl(indx).TxnCategory 				:= 		tbl_scadhocdtl(jdx).TxnCategory;
			   p_utdscadh.v_shareclassconvadhocdettbl(indx).UnitholderId 				:=  	tbl_scadhochdrdtl(idx).UnitholderId;
			   p_utdscadh.v_shareclassconvadhocdettbl(indx).ReferenceNumber     		:= 		tGeneratedNum;
			   p_utdscadh.v_classconadhcdettbl_custom(indx).FromFundId					:= 		tbl_scadhocdtl(jdx).FromFundId;
			   p_utdscadh.v_classconadhcdettbl_custom(indx).ToFundid					:= 		tbl_scadhocdtl(jdx).ToFundid;
			   p_utdscadh.v_classconadhcdettbl_custom(indx).UnitholderId				:= 		tbl_scadhochdrdtl(idx).UnitholderId;
			   p_utdscadh.v_classconadhcdettbl_custom(indx).ReferenceNumber				:= 		tGeneratedNum;	
			   --FCIS_12.4.0.0.0$HSBCUKTA_R6-Sprint23 :: UKTA-271 :: adding G1units and G2units :: Ayesha :: 16-SEP-2019 :: Starts
			   p_utdscadh.v_shareclassconvadhocdettbl(indx).G1Units				   	    := 		tbl_scadhocdtl(jdx).G1Units;
			   p_utdscadh.v_shareclassconvadhocdettbl(indx).G2Units					    := 		tbl_scadhocdtl(jdx).G2Units;
			   --FCIS_12.4.0.0.0$HSBCUKTA_R6-Sprint23 :: UKTA-271 :: adding G1units and G2units :: Ayesha :: 16-SEP-2019 :: ends
			   Dbg('p_utdscadh.v_classconadhcdettbl_custom(indx).DerivedConvFactor :: '||p_utdscadh.v_classconadhcdettbl_custom(indx).DerivedConvFactor);
		   jdx := tbl_scadhocdtl.Next(jdx);
		   End Loop;
	   End If;

		--FCIS_12.4.0.0.0$HSBCUKTA_R6-Sprint12:: UKTA-7145 : Agent Segement:: Tarun :: 09-Apr-2019 :: Start
		--- Fetching Intermediary Info
		If c_scadhocintermediary%ISOpen Then
		Close c_scadhocintermediary;
		End If;
		
		Open c_scadhocintermediary(tbl_scadhochdrdtl(idx).SequenceNumber);
		Fetch c_scadhocintermediary  Bulk Collect Into tbl_scadhocIntermediary LIMIT 10;
		--Default Intermediary for 1 Record can be 4 Rows A,N,I,O--
		Close c_scadhocintermediary;

		Dbg('tbl_scadhocIntermediary.Count :: '||tbl_scadhocIntermediary.Count);
		If tbl_scadhocIntermediary.Count > 0 Then
			Dbg('33333');
			Dbg('*******Befor Intermediary While Loop*****');
		  t_intcount := tbl_scadhocIntermediary.First;  
		  While (t_intcount is Not Null) Loop 
			Dbg('t_intcount :: '||t_intcount);

			Dbg('Going To Fill data for intermediary Entity ID::'||tbl_scadhocIntermediary(t_intcount).EntityID||' Entity Type:'||tbl_scadhocIntermediary(t_intcount).EntityType);
			p_utdscadh.v_eclsadhintermedtbl_custom(t_intcount).REFERENCENUMBER := p_utdscadh.v_classconadhchdrtbl_custom.ReferenceNumber;
			p_utdscadh.v_eclsadhintermedtbl_custom(t_intcount).UNITHOLDERID := p_utdscadh.v_shareclassconvadhochdrtbl.UnitholderId;
			p_utdscadh.v_eclsadhintermedtbl_custom(t_intcount).ENTITYID := tbl_scadhocIntermediary(t_intcount).EntityID;
			p_utdscadh.v_eclsadhintermedtbl_custom(t_intcount).ENTITYTYPE := tbl_scadhocIntermediary(t_intcount).EntityType;
			p_utdscadh.v_eclsadhintermedtbl_custom(t_intcount).SPLITPERCENTAGE := tbl_scadhocIntermediary(t_intcount).SplitPercentage;
			p_utdscadh.v_eclsadhintermedtbl_custom(t_intcount).FROMORTOLEG := 'F';
			
			t_intcount := tbl_scadhocIntermediary.Next(t_intcount);
		  End Loop;
		End If;
		--FCIS_12.4.0.0.0$HSBCUKTA_R6-Sprint12:: UKTA-7145 : Agent Segement:: Tarun :: 09-Apr-2019 :: End

	   Dbg('*****End of Filling data*****');
       
	   Dbg('CSPKS_REQ_GLOBAL.G_RES'||CSPKS_REQ_GLOBAL.G_RES);

	   If CSPKS_REQ_GLOBAL.G_RES IS NOT Null Then
		   CSPKS_REQ_GLOBAL.G_RES := Null;
	   End If;
		Dbg('before calling main p_utdscadh.v_classconadhchdrtbl_custom.AWDREFNO=>' || p_utdscadh.v_classconadhchdrtbl_custom.AWDREFNO);
	   Dbg('***************Going to call UTDSCADH Fn_Main Function*************');
	   If NOT sffn_main(p_utdscadh,p_action_code,p_source_operation) Then
		   Dbg('Something Goes Wrong In Fn_Main');
	   End If;
	   dbg('After calling main p_utdscadh.v_classconadhchdrtbl_custom.AWDREFNO=>' || p_utdscadh.v_classconadhchdrtbl_custom.AWDREFNO);
	   Dbg('Calling Success And Error Log Procedure');
	   Dbg('OVPKSS.GL_TBLERROR.Count :: '||OVPKSS.GL_TBLERROR.Count);
	   If OVPKSS.GL_TBLERROR.Count > 0 Then
	   kdx := OVPKSS.GL_TBLERROR.First;
           While (kdx Is Not Null) Loop
               Dbg('Err_code:'||OVPKSS.GL_TBLERROR(KDX).ERR_CODE);
               If OVPKSS.GL_TBLERROR(KDX).ERR_CODE <> 'ST-SAVE-004' Then
                    p_err_code:= OVPKSS.GL_TBLERROR(KDX).ERR_CODE;
					p_err_params:= OVPKSS.GL_TBLERROR(KDX).PARAMS;
                   Select MESSAGE
                   Into p_message
                   From ERTB_MSGS
                   Where ERR_CODE=p_err_code
				         And Rownum < 2;
					--Dbg('11111 p_message :: '||p_message);
					SPSTRINGDELIMITER(p_err_params, '~', tTbl, tCountSplit);
					DBG('tCountSplit:'||tCountSplit);
					If tCountSplit > 0 Then
						FOR I IN tTbl.First .. tTbl.LAST Loop
							Dbg('tbl(i)'||tTbl(I));
							DBG('BEFORE: p_message:'||p_message);
							STR:= '$'||I;
							Dbg('STR:'||STR);
							Select Replace(p_message, str, tTbl(i))
								Into p_message
							From dual;
							DBG(p_message);
						End Loop;
					End If;
					kdx:= Null;
               ELSE
                   kdx:= OVPKSS.GL_TBLERROR.NEXT(kdx);
               End If;
			   --This Procedure call when it is Error or success
			   spSuccessErrorlog(idx
	                             ,p_err_code
					             ,p_message
					            );
           End Loop;
		End If;
							  
	   If  OVPKSS.GL_TBLERROR.count>0 Then
		OVPKSS.GL_TBLERROR.Delete;
	   End If;
	   
	   -- Deleting Multirecords for multiple data upload
	   p_utdscadh.v_shareclassconvadhocdettbl.Delete;
	   p_utdscadh.v_classconadhcdettbl_custom.Delete;
	   --FCIS_12.4.0.0.0$HSBCUKTA_R6-Sprint12:: UKTA-7145 : Agent Segement:: Tarun :: 09-Apr-2019 :: Start
	   p_utdscadh.v_eclsadhintermedtbl_custom.Delete;
	   --FCIS_12.4.0.0.0$HSBCUKTA_R6-Sprint12:: UKTA-7145 : Agent Segement:: Tarun :: 09-Apr-2019 :: End
	   Commit;
	   
	   idx := tbl_scadhochdrdtl.Next(idx);
	  End Loop;
   End IF;
  Dbg('Data Successfully Uploaded');
  Dbg('Deleting Data From Bulk Tables');
  Delete From BulkShreClsImpAdhHdrTbl_Custom;
  Delete From BulkShreClsImpAdhDtlTbl_Custom;
  --FCIS_12.4.0.0.0$HSBCUKTA_R6-Sprint12:: UKTA-7145 : Agent Segement:: Tarun :: 09-Apr-2019 :: Start
  Delete From BulkShreClsImpAdINTTbl_Custom;
    --FCIS_12.4.0.0.0$HSBCUKTA_R6-Sprint12:: UKTA-7145 : Agent Segement:: Tarun :: 09-Apr-2019 :: End
  Commit;
  Dbg('End OF spBulkShreClsImpAdhcCon_Custom.sppopulate_shclass');
  Dbg('**********************************End**************************************');
Exception
	When Others Then
		Delete From BulkShreClsImpAdhHdrTbl_Custom;
		Delete From BulkShreClsImpAdhDtlTbl_Custom;
		Dbg('In When Others of spBulkShreClsImpAdhcCon_Custom');
		Dbg('ERROR IN spBulkShreClsImpAdhcCon_Custom:' || Substr(Sqlerrm, 1, 250));
		Commit;
End spBulkShreClsImpAdhcCon_Custom;
/
