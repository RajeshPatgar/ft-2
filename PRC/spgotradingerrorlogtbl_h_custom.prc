CREATE OR REPLACE PROCEDURE spGOTradingErrLogTbl_h_Custom(
                                                pKeyString          IN VARCHAR2,
                                                pTxnNumber     IN VARCHAR2,
                                                pErrorCode         IN VARCHAR2,
                                                pDescription    IN VARCHAR2,
                                                --pLegalEntity                 IN VARCHAR2)
                                                pManagementCompany                 IN VARCHAR2)
IS
/**********************************************************************************
  **  This source is part of the Oracle FLEXCUBE Investor Servicing Software System and is
  **  copyrighted by Oracle Financial Services Software Limited .

  **  All rights reserved.
  **  No part of this work may be reproduced, stored in a retrieval system,
  **  adopted or transmitted in any form or by any means, electronic, mechanical,
  **  photographic, graphic, optic recording or otherwise, translated in any language
  **  or computer language, without the prior written permission of
  **  Oracle Financial Services Software Limited .

  **  Oracle Financial Services Software Limited .
  **  10-11, SDF I, SEEPZ, Andheri (East),
  **  MUMBAI - 400 096.
  **  INDIA

  **  Copyright (c) 2016 by Oracle Financial Services Software Limited.
  **
  **  Package Name        : spGOTradingErrLogTbl_h_Custom
  **  Written by          : Praveen Kumar D
  **  Date of creation    : 01 Mar 2016
  **  Module                  : Interface
  **  Purpose                 : FCIS 8.2.JFAM.3.0  - R32
                                This package is used to log GO Errors
  CHANGE HISTORY

  ** Last Modified By        : Navtika Narang
  ** Last Modified on        : 13-Aug-2024
  ** Last Modified reason    : HSBC : TAO : Sub-TA (Global Orders) : Change from Legal Entity to MANCOM

*****************************************************************************/
PRAGMA AUTONOMOUS_TRANSACTION;
BEGIN
    INSERT INTO GOTRADINGERRORLOGTBL_CUSTOM(
                                                                KeyString,
                                                                TransactionNumber,
                                                                ErrorCode,
                                                                Description,
                                                                DATETIMESTAMP,
                                                                --LegalEntity
                                                                ManagementCompany
                                                                )
                                                VALUES(
                                                                pKeyString,
                                                                pTxnNumber,
                                                                pErrorCode,
                                                                pDescription,
                                                                SYSDATE,
                                                                --pLegalEntity);
                                                                pManagementCompany);
                COMMIT;
END spGOTradingErrLogTbl_h_Custom;
/