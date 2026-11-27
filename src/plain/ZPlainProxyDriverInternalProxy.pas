{*********************************************************}
{                                                         }
{                 Zeos Database Objects                   }
{           DBC Layer Proxy Connectivity Classes          }
{                                                         }
{        Originally written by Jan Baumgarten             }
{                                                         }
{*********************************************************}

{@********************************************************}
{    Copyright (c) 1999-2020 Zeos Development Group       }
{                                                         }
{ License Agreement:                                      }
{                                                         }
{ This library is distributed in the hope that it will be }
{ useful, but WITHOUT ANY WARRANTY; without even the      }
{ implied warranty of MERCHANTABILITY or FITNESS FOR      }
{ A PARTICULAR PURPOSE.  See the GNU Lesser General       }
{ Public License for more details.                        }
{                                                         }
{ The source code of the ZEOS Libraries and packages are  }
{ distributed under the Library GNU General Public        }
{ License (see the file COPYING / COPYING.ZEOS)           }
{ with the following  modification:                       }
{ As a special exception, the copyright holders of this   }
{ library give you permission to link this library with   }
{ independent modules to produce an executable,           }
{ regardless of the license terms of these independent    }
{ modules, and to copy and distribute the resulting       }
{ executable under terms of your choice, provided that    }
{ you also meet, for each linked independent module,      }
{ the terms and conditions of the license of that module. }
{ An independent module is a module which is not derived  }
{ from or based on this library. If you modify this       }
{ library, you may extend this exception to your version  }
{ of the library, but you are not obligated to do so.     }
{ If you do not wish to do so, delete this exception      }
{ statement from your version.                            }
{                                                         }
{                                                         }
{ The project web site is located on:                     }
{  http://zeoslib.sourceforge.net  (FORUM)                }
{  http://sourceforge.net/p/zeoslib/tickets/ (BUGTRACKER) }
{  http://svn.code.sf.net/p/zeoslib/code-0/trunk (SVN)    }
{                                                         }
{  http://www.sourceforge.net/projects/zeoslib.           }
{                                                         }
{                                                         }
{                                 Zeos Development Group. }
{********************************************************@}

unit ZPlainProxyDriverInternalProxy;

interface

{$I ZPlain.inc}

{$IF DEFINED(ENABLE_PROXY) AND DEFINED(ENABLE_INTERNAL_PROXY)}

uses
  Classes, ZPlainProxyDriverIntf, ZPlainProxyDriverSoapProxy;

function GetLastErrorStr: WideString; stdcall;
function GetInterface: IZDbcProxy; stdcall;

{$IFEND}

implementation

{$IF DEFINED(ENABLE_PROXY) AND DEFINED(ENABLE_INTERNAL_PROXY)}

uses SysUtils, ZClasses, {$IFNDEF NO_SAFECALL}ActiveX, ComObj,{$ENDIF} SOAPHTTPClient, ZExceptions, SOAPHTTPTrans, Types {$IFDEF HAVE_UNIT_URLCLIENT}, Net.URLClient, Net.HttpClient, System.Net.HttpClientComponent, ZLib, System.NetConsts{$ENDIF HAVE_UNIT_URLCLIENT}, Math;

type
  TZDbcProxy = class(TInterfacedObject, IZDbcProxy{$IFNDEF NO_SAFECALL}, ISupportErrorInfo{$ENDIF})
    protected
      FService: IZeosProxy;
      FConnectionID: WideString;
      FValidPublicKeys: TStringList;
      {$IFDEF HAVE_UNIT_URLCLIENT}
      HttpClient: THTTPClient;
      {$ENDIF}
      CBORUrl: String;
      FTOFU: Boolean;
      procedure CheckConnected;
      // this is necessary for safecall exception handling
      {$IFNDEF NO_SAFECALL}
      function InterfaceSupportsErrorInfo(const iid: TIID): HResult; stdcall;
      {$ENDIF}

      {$IFDEF TCERTIFICATE_HAS_PUBLICKEY}
      procedure ValidateServerCertificate(const Sender: TObject; const ARequest: TURLRequest; const Certificate: TCertificate; var Accepted: Boolean);
      procedure BeforePostData(const HTTPReqResp: THTTPReqResp; Client: THTTPClient);
      {$ENDIF}
    public
      // this is necessary for safecall exception handling
      {$IFNDEF NO_SAFECALL}
      function SafeCallException(ExceptObject: TObject; ExceptAddr: Pointer): HResult; override;
      {$ENDIF}

      procedure Connect(const UserName, Password, ServiceEndpoint, DbName: WideString; var Properties: WideString; out DbInfo: WideString); {$IFNDEF NO_SAFECALL}safecall;{$ENDIF}
      procedure Disconnect; {$IFNDEF NO_SAFECALL}safecall;{$ENDIF}
      procedure SetAutoCommit(const Value: LongBool); {$IFNDEF NO_SAFECALL}safecall;{$ENDIF}
      function StartTransaction: Integer; {$IFNDEF NO_SAFECALL}safecall;{$ENDIF}
      procedure Commit; {$IFNDEF NO_SAFECALL}safecall;{$ENDIF}
      procedure Rollback; {$IFNDEF NO_SAFECALL}safecall;{$ENDIF}
      function SetProperties(const Properties : WideString): WideString; {$IFNDEF NO_SAFECALL}safecall;{$ENDIF}
      function ExecuteStatement(const SQL, Parameters: WideString; const MaxRows: LongWord): WideString; {$IFNDEF NO_SAFECALL}safecall;{$ENDIF}
      function ExecuteStatementCb(const SQL, Parameters: WideString; const MaxRows: LongWord): {$IFDEF NO_SAFECALL}TStream{$ELSE}IStream{$ENDIF}; {$IFNDEF NO_SAFECALL}safecall;{$ENDIF}
      function GetTables(const Catalog, SchemaPattern, TableNamePattern, Types: WideString): WideString; {$IFNDEF NO_SAFECALL}safecall;{$ENDIF}
      function GetSchemas: WideString; {$IFNDEF NO_SAFECALL}safecall;{$ENDIF}
      function GetCatalogs: WideString; {$IFNDEF NO_SAFECALL}safecall;{$ENDIF}
      function GetTableTypes: WideString; {$IFNDEF NO_SAFECALL}safecall;{$ENDIF}
      function GetColumns(const Catalog, SchemaPattern, TableNamePattern, ColumnNamePattern: WideString): WideString; {$IFNDEF NO_SAFECALL}safecall;{$ENDIF}
      function GetTablePrivileges(const Catalog, SchemaPattern, TableNamePattern: WideString): WideString; {$IFNDEF NO_SAFECALL}safecall;{$ENDIF}
      function GetColumnPrivileges(const Catalog, Schema, Table, ColumnNamePattern: WideString): WideString; {$IFNDEF NO_SAFECALL}safecall;{$ENDIF}
      function GetPrimaryKeys(const Catalog, Schema, Table: WideString): WideString; {$IFNDEF NO_SAFECALL}safecall;{$ENDIF}
      function GetImportedKeys(const Catalog, Schema, Table: WideString): WideString; {$IFNDEF NO_SAFECALL}safecall;{$ENDIF}
      function GetExportedKeys(const Catalog, Schema, Table: WideString): WideString; {$IFNDEF NO_SAFECALL}safecall;{$ENDIF}
      function GetCrossReference(const PrimaryCatalog, PrimarySchema, PrimaryTable, ForeignCatalog, ForeignSchema, ForeignTable: WideString): WideString; {$IFNDEF NO_SAFECALL}safecall;{$ENDIF}
      function GetIndexInfo(const Catalog, Schema, Table: WideString; const Unique, Approximate: LongBool):WideString; {$IFNDEF NO_SAFECALL}safecall;{$ENDIF}
      function GetSequences(const Catalog, SchemaPattern, SequenceNamePattern : WideString ): WideString; {$IFNDEF NO_SAFECALL}safecall;{$ENDIF}
      function GetTriggers(const Catalog, SchemaPattern, TableNamePattern, TriggerNamePattern: WideString): WideString; {$IFNDEF NO_SAFECALL}safecall;{$ENDIF}
      function GetProcedures(const Catalog, SchemaPattern, ProcedureNamePattern : WideString): WideString; {$IFNDEF NO_SAFECALL}safecall;{$ENDIF}
      function GetProcedureColumns(const Catalog, SchemaPattern, ProcedureNamePattern, ColumnNamePattern: WideString): WideString; {$IFNDEF NO_SAFECALL}safecall;{$ENDIF}
      function GetCharacterSets(): WideString; {$IFNDEF NO_SAFECALL}safecall;{$ENDIF}
      function GetPublicKeys: WideString; overload; {$IFNDEF NO_SAFECALL}safecall;{$ENDIF}
      function GetPublicKeys(EndPoint: WideString): WideString; overload; {$IFNDEF NO_SAFECALL}safecall;{$ENDIF}


      constructor Create;
      destructor Destroy; override;
  end;

  TBuffer = Class
    public
      MinByte: LongInt;
      MaxByte: LongInt;
      LastByte: LongInt;
      Position: Integer;
      Buffer: Array[1..1024] of Byte;
  end;

  TStreamBuffer = Class(TStream)
    private
    protected
      FBaseStream: TStream;
      MinPos: Cardinal;
      MaxPos: Cardinal;
      Buffer1: TBuffer;
      Buffer2: TBuffer;
      CurrentBuf: TBuffer;
      OtherBuf: TBuffer;
      FPosition: Int64;
      function GetSize: Int64; override;
      procedure SwapBuffers;
      procedure PrepareBuffer(TargetPos: LongInt);
    public
      function Read(var Buffer; Count: Longint): Longint; override;
      function Write(const Buffer; Count: Longint): Longint; override;
      function Seek(Offset: Longint; Origin: Word): Longint; override;
      function CopyFrom(Source: TStream; Count: Int64): Int64;
      constructor Create(BaseStream: TStream);
      destructor Destroy; override;
  End;

var
  LastErrorStr: UnicodeString;

function GetLastErrorStr: WideString; stdcall;
begin
  Result := LastErrorStr;
end;

function GetInterface: IZDbcProxy; stdcall;
begin
  try
    result := TZDbcProxy.Create as IZDbcProxy;
  except
    on E: Exception do begin
      LastErrorStr := E.Message;
      result := nil;
    end;
  end;
end;

procedure TZDbcProxy.CheckConnected;
begin
  if not Assigned(FService) then
    raise EZSQLException.Create('No connection has been established yet!');
end;

{$IFNDEF NO_SAFECALL}
function TZDbcProxy.InterfaceSupportsErrorInfo(const iid: TIID): HResult; stdcall;
begin
  if GetInterfaceEntry(iid) <> nil then
    Result := S_OK else
    Result := S_FALSE;
end;

function TZDbcProxy.SafeCallException(ExceptObject: TObject; ExceptAddr: Pointer): HResult;
begin
  Result := HandleSafeCallException(ExceptObject, ExceptAddr, StringToGUID('{374CAA55-95CD-44FE-8FF3-F90BF8D1DF8C}'), 'libzdbcproxy.dll', '');
end;
{$ENDIF}

constructor TZDbcProxy.Create;
begin
  FService := nil;
  FValidPublicKeys := TStringList.Create;
  FValidPublicKeys.Delimiter := ':';
end;

destructor TZDbcProxy.Destroy;
begin
 if Assigned(FValidPublicKeys) then
   FreeAndNil(FValidPublicKeys);
 FService := nil;
end;

{$IFDEF TCERTIFICATE_HAS_PUBLICKEY}
procedure TZDbcProxy.ValidateServerCertificate(const Sender: TObject; const ARequest: TURLRequest; const Certificate: TCertificate; var Accepted: Boolean);
var
  PubKey: String;
begin
  PubKey := LowerCase(Certificate.PublicKey);
  Accepted := FValidPublicKeys.Count = 0;
  if Accepted then begin
    if PubKey <> '' then
      FValidPublicKeys.Add(PubKey)
  end else
    Accepted := 0 <= FValidPublicKeys.IndexOf(PubKey);
end;

procedure TZDbcProxy.BeforePostData(const HTTPReqResp: THTTPReqResp; Client: THTTPClient);
begin
  if FTOFU then
    HTTPReqResp.HTTP.OnValidateServerCertificate := ValidateServerCertificate;
  HTTPReqResp.AutomaticDecompression := [THTTPCompressionMethod.Deflate, THTTPCompressionMethod.GZip];
  //HTTPReqResp.HTTP.AcceptEncoding := 'gzip, deflate';
end;
{$ENDIF}

procedure TZDbcProxy.Connect(const UserName, Password, ServiceEndpoint, DbName: WideString; var Properties: WideString; out DbInfo: WideString); {$IFNDEF NO_SAFECALL}safecall;{$ENDIF}
var
  Url: String;
  FRIO: THTTPRIO;
  MyInProperties: UnicodeString;
  MyOutProperties: UnicodeString;
  MyDbInfo: UnicodeString;
  PropList: TStringList;
  Certs: String;
  x: Integer;
begin
  FRIO := THTTPRIO.Create(nil);
  Url := ServiceEndpoint;
  FRIO.HTTPWebNode.InvokeOptions := [];
  PropList := TStringList.Create;
  try
    PropList.DelimitedText := Properties;
    {$IFDEF TCERTIFICATE_HAS_PUBLICKEY}
    FTOFU := PropList.IndexOfName('TofuPubKeys') > 0;
    FRIO.HTTPWebNode.OnBeforePost := BeforePostData;
    if FTOFU then begin
      Certs := LowerCase(Trim(PropList.Values['TofuPubKeys']));
      if Certs <> 'yes' then
        FValidPublicKeys.DelimitedText := Certs;
    end;
    {$ENDIF}
  finally
    FreeAndNil(PropList);
  end;
  FService := GetIZeosProxy(false, Url, FRIO);
  if Assigned(FService) then begin
    MyInProperties := Properties;
    FConnectionID := FService.Connect(UserName, Password, DbName, MyInProperties, MyOutProperties, MyDbInfo);
    Properties := MyOutProperties;
    DbInfo := MyDbInfo;
    {$IFDEF HAVE_UNIT_URLCLIENT}
    HttpClient := THttpClient.Create;
    HttpClient.AcceptEncoding := 'deflate';
    HttpClient.CustomHeaders['Authorization'] := 'Bearer ' + FConnectionID;
    x := Pos(WideString('://'), ServiceEndpoint);
    x := Pos('/', ServiceEndpoint, x + 3);
    if x > 0 then begin
      CBORUrl := copy(ServiceEndpoint, 1, x);
      CBORUrl := CBORUrl + 'ZeosProxy/cborquery';
    end;
    {$IFDEF TCERTIFICATE_HAS_PUBLICKEY}
    HttpClient.OnValidateServerCertificate := ValidateServerCertificate;
    {$ENDIF}
    {$ENDIF}
  end else begin
    FreeAndNil(FRIO);
  end;
end;

procedure TZDbcProxy.Disconnect; {$IFNDEF NO_SAFECALL}safecall;{$ENDIF}
begin
 CheckConnected;
 try
   FService.Disconnect(FConnectionID);
   {$IFDEF HAVE_UNIT_URLCLIENT}
   if Assigned(HttpClient) then
     FreeAndNil(HttpClient);
   {$ENDIF}
 finally
   FConnectionID := '';
 end;
end;

procedure TZDbcProxy.SetAutoCommit(const Value: LongBool); {$IFNDEF NO_SAFECALL}safecall;{$ENDIF}
begin
  CheckConnected;
  FService.SetAutoCommit(FConnectionID, Value);
end;

function TZDbcProxy.StartTransaction: Integer; {$IFNDEF NO_SAFECALL}safecall;{$ENDIF}
begin
  CheckConnected;
  Result := FService.StartTransaction(FConnectionID);
end;

procedure TZDbcProxy.Commit; {$IFNDEF NO_SAFECALL}safecall;{$ENDIF}
begin
  CheckConnected;
  FService.Commit(FConnectionID);
end;

procedure TZDbcProxy.Rollback; {$IFNDEF NO_SAFECALL}safecall;{$ENDIF}
begin
  CheckConnected;
  FService.Rollback(FConnectionID);
end;

function TZDbcProxy.SetProperties(const Properties : WideString): WideString; {$IFNDEF NO_SAFECALL}safecall;{$ENDIF}
begin
  CheckConnected;
  Result := FService.SetProperties(FConnectionID, Properties);
end;

function TZDbcProxy.ExecuteStatement(const SQL, Parameters: WideString; const MaxRows: LongWord): WideString; {$IFNDEF NO_SAFECALL}safecall;{$ENDIF}
begin
  CheckConnected;
  Result := FService.ExecuteStatement(FConnectionID, SQL, Parameters, MaxRows);
end;

function TZDbcProxy.ExecuteStatementCb(const SQL, Parameters: WideString; const MaxRows: LongWord): {$IFDEF NO_SAFECALL}TStream{$ELSE}IStream{$ENDIF}; {$IFNDEF NO_SAFECALL}safecall;{$ENDIF}
{$IFDEF HAVE_UNIT_URLCLIENT}
var
  Query: String;
  Req: TStringStream;
  Res: TMemoryStream;
  Rsp: IHTTPResponse;
{$ENDIF}
begin
  {$IFDEF HAVE_UNIT_URLCLIENT}
  try
    Res := TMemoryStream.Create;
    Query := '<query><sql>';
    Query := Query + XMLEncode(SQL) + '</sql>';
    Query := Query + Parameters;
    Query := Query + '</query>';
    Req := TStringStream.Create(Query, CP_UTF8);
    try
      Rsp := HttpClient.Put(CBORUrl, Req, Res);
    finally
      FreeAndNil(Req);
    end;

    if Assigned(Res) then
      {$IFNDEF NO_SAFECALL}
      if Rsp.ContentEncoding = 'deflate' then
        Result := TStreamAdapter.Create(TStreamBuffer.Create(TZDecompressionStream.Create(Res, -15, True)), soOwned)
      else
        Result := TStreamAdapter.Create(Res, soOwned)
      {$ELSE}
      Result := Res
      {$ENDIF}
    else
      Result := nil;
  except
    if Assigned(Res) then
      FreeAndNil(Res);
    raise;
  end;
  {$ELSE}
  raise Exception.Create('Cannot execute CBOR query in this version of Delphi.');
  {$ENDIF}
end;

function TZDbcProxy.GetTables(const Catalog, SchemaPattern, TableNamePattern, Types: WideString): WideString; {$IFNDEF NO_SAFECALL}safecall;{$ENDIF}
begin
  CheckConnected;
  Result := FService.GetTables(FConnectionID, Catalog, SchemaPattern, TableNamePattern, Types);
end;

function TZDbcProxy.GetSchemas: WideString; {$IFNDEF NO_SAFECALL}safecall;{$ENDIF}
begin
  CheckConnected;
  Result := FService.GetSchemas(FConnectionID);
end;

function TZDbcProxy.GetCatalogs: WideString; {$IFNDEF NO_SAFECALL}safecall;{$ENDIF}
begin
  CheckConnected;
  Result := FService.GetCatalogs(FConnectionID);
end;

function TZDbcProxy.GetTableTypes: WideString; {$IFNDEF NO_SAFECALL}safecall;{$ENDIF}
begin
  CheckConnected;
  Result := FService.GetTableTypes(FConnectionID);
end;

function TZDbcProxy.GetColumns(const Catalog, SchemaPattern, TableNamePattern, ColumnNamePattern: WideString): WideString; {$IFNDEF NO_SAFECALL}safecall;{$ENDIF}
begin
  CheckConnected;
  Result := FService.GetColumns(FConnectionID, Catalog, SchemaPattern, TableNamePattern, ColumnNamePattern);
end;

function TZDbcProxy.GetTablePrivileges(const Catalog, SchemaPattern, TableNamePattern: WideString): WideString; {$IFNDEF NO_SAFECALL}safecall;{$ENDIF}
begin
  CheckConnected;
  Result := FService.GetTablePrivileges(FConnectionID, Catalog, SchemaPattern, TableNamePattern);
end;

function TZDbcProxy.GetColumnPrivileges(const Catalog, Schema, Table, ColumnNamePattern: WideString): WideString; {$IFNDEF NO_SAFECALL}safecall;{$ENDIF}
begin
  CheckConnected;
  Result := FService.GetColumnPrivileges(FConnectionID, Catalog, Schema, Table, ColumnNamePattern);
end;

function TZDbcProxy.GetPrimaryKeys(const Catalog, Schema, Table: WideString): WideString; {$IFNDEF NO_SAFECALL}safecall;{$ENDIF}
begin
  CheckConnected;
  Result := FService.GetPrimaryKeys(FConnectionID, Catalog, Schema, Table);
end;

function TZDbcProxy.GetImportedKeys(const Catalog, Schema, Table: WideString): WideString; {$IFNDEF NO_SAFECALL}safecall;{$ENDIF}
begin
  CheckConnected;
  Result := FService.GetImportedKeys(FConnectionID, Catalog, Schema, Table);
end;

function TZDbcProxy.GetExportedKeys(const Catalog, Schema, Table: WideString): WideString; {$IFNDEF NO_SAFECALL}safecall;{$ENDIF}
begin
  CheckConnected;
  Result := FService.GetExportedKeys(FConnectionID, Catalog, Schema, Table);
end;

function TZDbcProxy.GetCrossReference(const PrimaryCatalog, PrimarySchema, PrimaryTable, ForeignCatalog, ForeignSchema, ForeignTable: WideString): WideString; {$IFNDEF NO_SAFECALL}safecall;{$ENDIF}
begin
  CheckConnected;
  Result := FService.GetCrossReference(FConnectionID, PrimaryCatalog, PrimarySchema, PrimaryTable, ForeignCatalog, ForeignSchema, ForeignTable);
end;

function TZDbcProxy.GetIndexInfo(const Catalog, Schema, Table: WideString; const Unique, Approximate: LongBool):WideString; {$IFNDEF NO_SAFECALL}safecall;{$ENDIF}
begin
  CheckConnected;
  Result := FService.GetIndexInfo(FConnectionID, Catalog, Schema, Table, Unique, Approximate);
end;

function TZDbcProxy.GetSequences(const Catalog, SchemaPattern, SequenceNamePattern : WideString ): WideString; {$IFNDEF NO_SAFECALL}safecall;{$ENDIF}
begin
  CheckConnected;
  Result := FService.GetSequences(FConnectionID, Catalog, SchemaPattern, SequenceNamePattern);
end;

function TZDbcProxy.GetTriggers(const Catalog, SchemaPattern, TableNamePattern, TriggerNamePattern: WideString): WideString; {$IFNDEF NO_SAFECALL}safecall;{$ENDIF}
begin
  CheckConnected;
  Result := FService.GetTriggers(FConnectionID, Catalog, SchemaPattern, TableNamePattern, TriggerNamePattern);
end;

function TZDbcProxy.GetProcedures(const Catalog, SchemaPattern, ProcedureNamePattern : WideString): WideString; {$IFNDEF NO_SAFECALL}safecall;{$ENDIF}
begin
  CheckConnected;
  Result := FService.GetProcedures(FConnectionID, Catalog, SchemaPattern, ProcedureNamePattern);
end;

function TZDbcProxy.GetProcedureColumns(const Catalog, SchemaPattern, ProcedureNamePattern, ColumnNamePattern: WideString): WideString; {$IFNDEF NO_SAFECALL}safecall;{$ENDIF}
begin
  CheckConnected;
  Result := FService.GetProcedureColumns(FConnectionID, Catalog, SchemaPattern, ProcedureNamePattern, ColumnNamePattern);
end;

function TZDbcProxy.GetCharacterSets(): WideString; {$IFNDEF NO_SAFECALL}safecall;{$ENDIF}
begin
 CheckConnected;
 Result := FService.GetCharacterSets(FConnectionID);
end;

function TZDbcProxy.GetPublicKeys: WideString; {$IFNDEF NO_SAFECALL}safecall;{$ENDIF}
begin
  CheckConnected;
  Result := FService.GetPublicKeys;
  if Result <> '' then
    FValidPublicKeys.DelimitedText := LowerCase(Result)
  else
    Result := FValidPublicKeys.DelimitedText;
end;

function TZDbcProxy.GetPublicKeys(EndPoint: WideString): WideString; {$IFNDEF NO_SAFECALL}safecall;{$ENDIF}
var
  Url: String;
  FRIO: THTTPRIO;
  MyService: IZeosProxy;
begin
  FRIO := THTTPRIO.Create(nil);
  Url := Endpoint;
  FRIO.HTTPWebNode.InvokeOptions := [soIgnoreInvalidCerts];
  MyService := GetIZeosProxy(false, Url, FRIO);
  if Assigned(MyService) then
    Result := MyService.GetPublicKeys
  else
    FreeAndNil(FRIO);
end;

{------------------------------------------------------------------------------}

constructor TStreamBuffer.Create(BaseStream: TStream);
begin
  inherited Create;
  FBaseStream := BaseStream;
  Buffer1 := TBuffer.Create;
  Buffer1.Position := 1;
  Buffer2 := TBuffer.Create;
  Buffer2.Position := 2;
  CurrentBuf := Buffer1;
  CurrentBuf.MinByte := 1;
  CurrentBuf.MaxByte := High(CurrentBuf.Buffer);
  CurrentBuf.LastByte := 0;
  OtherBuf := Buffer2;
  OtherBuf.MinByte := -1;
  OtherBuf.MaxByte := -1;
  OtherBuf.LastByte := -1;
end;

destructor TStreamBuffer.Destroy;
begin
  if Assigned(Buffer1) then
    FreeAndNil(Buffer1);
  if Assigned(Buffer2) then
    FreeAndNil(Buffer2);
  if Assigned(FBaseStream) then
    FreeAndNil(FBaseStream);
  inherited;
end;

procedure TStreamBuffer.SwapBuffers;
var
  SwapBuffer: TBuffer;
begin
  SwapBuffer := CurrentBuf;
  CurrentBuf := OtherBuf;
  OtherBuf := SwapBuffer;
end;

procedure TStreamBuffer.PrepareBuffer(TargetPos: LongInt);
var
  MyTargetPos: Int64;
  StartIdx: Integer;
  Count: Integer;
begin
  if FPosition = CurrentBuf.MaxByte then begin
    // nächsten Block laden
    if CurrentBuf.MinByte < OtherBuf.MinByte then begin
      // Otherbuf liegt bereits hinter Currentbuf und muß nur entsprechend beladen werden
      SwapBuffers;
      PrepareBuffer(TargetPos);
    end else begin
      // Otherbuf liegt vor Currentbuf und muß entsprechend vorbereitet werden.
      OtherBuf.MinByte := CurrentBuf.MaxByte + 1;
      Otherbuf.LastByte := CurrentBuf.MaxByte;
      OtherBuf.MaxByte := OtherBuf.MinByte + High(OtherBuf.Buffer) - 1;
      SwapBuffers;
      PrepareBuffer(TargetPos);
    end;
  end else if FPosition < CurrentBuf.MaxByte then begin
    // mehr Daten in den aktuellen Block laden
    MyTargetPos := Min(CurrentBuf.MaxByte, TargetPos);
    if MyTargetPos > CurrentBuf.LastByte then begin
      StartIdx := CurrentBuf.LastByte - CurrentBuf.MinByte + 2;
      Count := MyTargetPos - CurrentBuf.LastByte;
      Count := FBaseStream.Read(CurrentBuf.Buffer[StartIdx], Count);
      CurrentBuf.LastByte := CurrentBuf.LastByte + Count;
    end;
  end else begin
    // Fehler - Position ist irgendwie über das Ende hinaus geschossen
    raise Exception.Create('FPosition should never be higher than CurrentBuf.MaxByte');
  end;
end;

function TStreamBuffer.Read(var Buffer; Count: Longint): Longint;
var
  BytesRead: Integer;
  TargetPos: LongInt;
  ByteCount: LongInt;
  StartPos: Integer;
  PBuffer: PByte;
begin
  PBuffer := @Byte(Buffer);
  BytesRead := 0;
  TargetPos := FPosition + Count;
  ByteCount := 1;

  while (FPosition <> TargetPos) and (ByteCount <> 0) do begin
    if CurrentBuf.LastByte < TargetPos then PrepareBuffer(TargetPos);
    ByteCount := Min(TargetPos, CurrentBuf.LastByte);
    ByteCount := ByteCount - FPosition;
    StartPos := FPosition - CurrentBuf.MinByte + 2;
    Move(CurrentBuf.Buffer[StartPos], PBuffer^, ByteCount);
    Inc(PBuffer, ByteCount);
    Inc(BytesRead, ByteCount);
    Inc(FPosition, ByteCount);
  end;

  Result := BytesRead;
end;

function TStreamBuffer.Write(const Buffer; Count: Longint): Longint;
begin
  raise Exception.Create('Write is not supported.');
end;

function TStreamBuffer.Seek(Offset: Longint; Origin: Word): Longint;
begin
  case Origin of
    Ord(soBeginning): begin
      if Offset < FPosition then begin
        if (Offset >= (CurrentBuf.MinByte - 1)) and (Offset <= CurrentBuf.LastByte) then begin
          FPosition := Offset;
        end else if (Offset >= OtherBuf.MinByte - 1) and (Offset <= OtherBuf.LastByte) then begin
          SwapBuffers;
          FPosition := Offset;
        end else begin
          raise Exception.Create('Cannot seek to position ' + IntToStr(Offset));
        end;
      end else if Offset > FPosition then begin
        while CurrentBuf.MaxByte < Offset do begin
          PrepareBuffer(Offset);
          FPosition := Min(CurrentBuf.MaxByte, Offset);
        end;
        FPosition := Min(Offset, CurrentBuf.LastByte);
      end;
    end;
    Ord(soCurrent): begin
      Seek(FPosition + Offset, soBeginning);
    end;
    Ord(soEnd): begin
      raise Exception.Create('Seeking from the End is not supported.');
    end;
  end;

  Result := FPosition;
end;

function TStreamBuffer.CopyFrom(Source: TStream; Count: Int64): Int64;
begin
  raise Exception.Create('CopyFrom is not supported.');
end;

function TStreamBuffer.GetSize: Int64;
begin
  Result := FBaseStream.Size;
end;

initialization
  LastErrorStr := 'No Error happened yet!'

{$IFEND}

end.
