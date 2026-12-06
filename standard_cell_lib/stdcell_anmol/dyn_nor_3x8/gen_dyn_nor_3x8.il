;=============================================================================
; File: gen_dyn_nor_3x8.il
; Target: stdcell_anmol / dyn_nor_3x8 (gpdk180)
;=============================================================================

procedure( snapGrid(val)
    round(val * 200.0) / 200.0
)

procedure( getPinCenter(inst termName)
    let((term pin fig bbox pt)
        term = dbFindTermByName(inst~>master termName)
        when(term
            pin = car(term~>pins)
            when(pin
                fig = car(pin~>figs)
                when(fig
                    bbox = dbTransformBBox(fig~>bBox inst~>transform)
                    pt = list(
                        snapGrid((caar(bbox) + caadr(bbox)) / 2.0)
                        snapGrid((cadar(bbox) + cadadr(bbox)) / 2.0)
                    )
                )
            )
        )
        pt
    )
)

procedure( drawNetPath(cv net layer width pts)
    let((fig)
        fig = dbCreatePath(cv list(layer "drawing") pts width)
        when(fig && net dbAddFigToNet(fig net))
        fig
    )
)

procedure( createPinAndLabel(cv netName layer x y)
    let((net rect pin sx sy)
        sx   = snapGrid(x)
        sy   = snapGrid(y)
        net  = dbMakeNet(cv netName)
        rect = dbCreateRect(cv list(layer "pin") list(sx-0.18:sy-0.18 sx+0.18:sy+0.18))
        pin  = dbCreatePin(net rect)
        dbCreateLabel(cv list(layer "drawing") sx:sy netName "centerCenter" "R0" "stick" 0.25)
        net
    )
)

procedure( placeViaOnNet(cv tf net viaName pt)
    let((x y f1 f2 f3 f4 f5)
        x = snapGrid(car(pt))
        y = snapGrid(cadr(pt))
        cond(
            ; Stacked Poly -> Cont -> Metal1 -> Via1 -> Metal2 (no M1 notch)
            (viaName == "M2_PO_STACK"
                f1 = dbCreateRect(cv list("Poly"   "drawing") list(x-0.32:y-0.32 x+0.32:y+0.32))
                f2 = dbCreateRect(cv list("Cont"   "drawing") list(x-0.10:y-0.10 x+0.10:y+0.10))
                f3 = dbCreateRect(cv list("Metal1" "drawing") list(x-0.22:y-0.22 x+0.22:y+0.22))
                f4 = dbCreateRect(cv list("Via1"   "drawing") list(x-0.10:y-0.10 x+0.10:y+0.10))
                f5 = dbCreateRect(cv list("Metal2" "drawing") list(x-0.22:y-0.22 x+0.22:y+0.22))
                when(net
                    dbAddFigToNet(f1 net) dbAddFigToNet(f2 net) dbAddFigToNet(f3 net)
                    dbAddFigToNet(f4 net) dbAddFigToNet(f5 net)
                )
            )
            (viaName == "M2_M1"
                f1 = dbCreateRect(cv list("Metal1" "drawing") list(x-0.22:y-0.22 x+0.22:y+0.22))
                f2 = dbCreateRect(cv list("Via1"   "drawing") list(x-0.10:y-0.10 x+0.10:y+0.10))
                f3 = dbCreateRect(cv list("Metal2" "drawing") list(x-0.22:y-0.22 x+0.22:y+0.22))
                when(net dbAddFigToNet(f1 net) dbAddFigToNet(f2 net) dbAddFigToNet(f3 net))
            )
            (viaName == "M1_NWELL"
                f1 = dbCreateRect(cv list("Oxide"  "drawing") list(x-0.32:y-0.32 x+0.32:y+0.32))
                f2 = dbCreateRect(cv list("Nimp"   "drawing") list(x-0.54:y-0.54 x+0.54:y+0.54))
                f3 = dbCreateRect(cv list("Cont"   "drawing") list(x-0.10:y-0.10 x+0.10:y+0.10))
                f4 = dbCreateRect(cv list("Metal1" "drawing") list(x-0.22:y-0.22 x+0.22:y+0.22))
                when(net dbAddFigToNet(f1 net) dbAddFigToNet(f2 net) dbAddFigToNet(f3 net) dbAddFigToNet(f4 net))
            )
        )
    )
)

procedure( placeMosAuto(cv pdkLib cellName instName x y orient wUm lUm isPmos)
    let((master params pName pType pDef val wStr lStr)
        master = dbOpenCellViewByType(pdkLib cellName "layout" "maskLayout" "r")
        wStr   = sprintf(nil "%dn" round(wUm * 1000))
        lStr   = sprintf(nil "%dn" round(lUm * 1000))
        params = nil

        foreach(p master~>parameters~>value
            pName = p~>name
            pType = p~>valueType
            pDef  = p~>value
            cond(
                ((pName == "w" || pName == "fw" || pName == "wf")
                    val = if(pType == "string" wStr
                              if(numberp(pDef) && pDef < 1e-3 wUm*1e-6 wUm))
                    params = cons(list(pName pType val) params)
                )
                (pName == "l"
                    val = if(pType == "string" lStr
                              if(numberp(pDef) && pDef < 1e-3 lUm*1e-6 lUm))
                    params = cons(list(pName pType val) params)
                )
                (pName == "fingers"
                    val = if(pType == "string" "1" 1)
                    params = cons(list(pName pType val) params)
                )
                ((pName == "bodytie_type" || pName == "tap")
                    when(pType == "string"
                        params = cons(list(pName "string" "Detached") params)
                    )
                )
                (pName == "leftTap"
                    when(!isPmos
                        val = if(pType == "boolean" t "TRUE")
                        params = cons(list(pName pType val) params)
                    )
                )
                (pName == "topTap"
                    when(isPmos
                        val = if(pType == "boolean" t "TRUE")
                        params = cons(list(pName pType val) params)
                    )
                )
            )
        )
        dbCreateParamInst(cv master instName list(snapGrid(x) snapGrid(y)) orient 1 params)
    )
)

procedure( connectGateToM2(cv tf net gPt xVia yBus)
    let((gX gY)
        gX   = snapGrid(car(gPt))
        gY   = snapGrid(cadr(gPt))
        xVia = snapGrid(xVia)
        yBus = snapGrid(yBus)

        drawNetPath(cv net "Poly" 0.20 list(gX:gY gX:yBus xVia:yBus))
        placeViaOnNet(cv tf net "M2_PO_STACK" xVia:yBus)
    )
)

procedure( genDynNor3x8()
    let((libName cellName pdkLib lUm pmosW nmosW
         cv tf xPitch xMin xBusStart xMax
         yGnd yClkBot yFooter yNet1
         yI0b yI0 yNmBot yI1b yI1 yNmMid yI2b yI2 yNmTop
         yClkTop yPmos yVdd
         netVdd netGnd netNet1 netClk netI0 netI0b netI1 netI1b netI2 netI2b
         netOp colMap colCfg col x xVia xTap
         nmTopName nmMidName nmBotName
         pmInst nmTop nmMid nmBot nmFooter
         pD pS pG pB nTopD nTopS nTopG nTopB
         nMidD nMidS nMidG nMidB nBotD nBotS nBotG nBotB fD fS fG fB
         yBusTop yBusMid yBusBot netBusTop netBusMid netBusBot)

        ; --- Configuration ---
        libName  = "stdcell_anmol"
        cellName = "dyn_nor_3x8"
        pdkLib   = "gpdk180"
        lUm      = 0.18
        pmosW    = 0.80
        nmosW    = 0.40

        ; --- Grid-Aligned Floorplan (microns) ---
        xPitch    = 5.8
        xMin      = -2.6
        xBusStart = -1.6
        xMax      = (7 * xPitch) + 4.4

        yGnd      = 0.0
        yClkBot   = 1.2
        yFooter   = 2.4
        yNet1     = 4.6
        yI0b      = 5.8
        yI0       = 6.8
        yNmBot    = 8.0
        yI1b      = 10.8
        yI1       = 11.8
        yNmMid    = 13.0
        yI2b      = 15.8
        yI2       = 16.8
        yNmTop    = 18.0
        yClkTop   = 20.8
        yPmos     = 22.2
        yVdd      = 25.8

        ; --- Open Layout View ---
        cv = dbOpenCellViewByType(libName cellName "layout" "maskLayout" "w")
        unless(cv
            error("Could not open %s/%s/layout. Close it if currently open." libName cellName)
        )
        tf = techGetTechFile(cv)

        ; --- 1. Continuous Nwell for PMOS Row + Nwell Taps ---
        dbCreateRect(cv list("Nwell" "drawing") list(xMin-0.6:yPmos-1.0 xMax+0.6:yVdd+1.2))

        ; --- 2. Power Rails (Metal1) & net1 Bus (Metal2) ---
        netVdd  = createPinAndLabel(cv "vdd!" "Metal1" xMin+0.4 yVdd)
        drawNetPath(cv netVdd "Metal1" 0.60 list(xMin:yVdd xMax:yVdd))

        netGnd  = createPinAndLabel(cv "gnd!" "Metal1" xMin+0.4 yGnd)
        drawNetPath(cv netGnd "Metal1" 0.60 list(xMin:yGnd xMax:yGnd))

        netNet1 = dbMakeNet(cv "net1")
        drawNetPath(cv netNet1 "Metal2" 0.36 list(xBusStart:yNet1 xMax-0.4:yNet1))

        ; --- 3. Horizontal Input Buses (Metal2 = 0.36um) ---
        netClk = createPinAndLabel(cv "clk" "Metal2" xMin+0.4 yClkTop)
        drawNetPath(cv netClk "Metal2" 0.36
            list((3.5 * xPitch)+3.4:yClkBot xMin:yClkBot xMin:yClkTop xMax-0.4:yClkTop))

        netI2  = createPinAndLabel(cv "i2"  "Metal2" xBusStart+0.4 yI2)
        drawNetPath(cv netI2  "Metal2" 0.36 list(xBusStart:yI2  xMax-0.4:yI2))
        netI2b = createPinAndLabel(cv "i2b" "Metal2" xBusStart+0.4 yI2b)
        drawNetPath(cv netI2b "Metal2" 0.36 list(xBusStart:yI2b xMax-0.4:yI2b))

        netI1  = createPinAndLabel(cv "i1"  "Metal2" xBusStart+0.4 yI1)
        drawNetPath(cv netI1  "Metal2" 0.36 list(xBusStart:yI1  xMax-0.4:yI1))
        netI1b = createPinAndLabel(cv "i1b" "Metal2" xBusStart+0.4 yI1b)
        drawNetPath(cv netI1b "Metal2" 0.36 list(xBusStart:yI1b xMax-0.4:yI1b))

        netI0  = createPinAndLabel(cv "i0"  "Metal2" xBusStart+0.4 yI0)
        drawNetPath(cv netI0  "Metal2" 0.36 list(xBusStart:yI0  xMax-0.4:yI0))
        netI0b = createPinAndLabel(cv "i0b" "Metal2" xBusStart+0.4 yI0b)
        drawNetPath(cv netI0b "Metal2" 0.36 list(xBusStart:yI0b xMax-0.4:yI0b))

        ; --- 4. Footer Transistor (NM26) ---
        nmFooter = placeMosAuto(cv pdkLib "nmos" "NM26" (3.5 * xPitch) yFooter "R0" nmosW lUm nil)
        fD = getPinCenter(nmFooter "D")
        fS = getPinCenter(nmFooter "S")
        fG = getPinCenter(nmFooter "G")
        fB = getPinCenter(nmFooter "B")
        when(fD
            drawNetPath(cv netNet1 "Metal1" 0.30 list(fD car(fD):yNet1))
            placeViaOnNet(cv tf netNet1 "M2_M1" car(fD):yNet1)
        )
        when(fS drawNetPath(cv netGnd "Metal1" 0.30 list(fS car(fS):yGnd)))
        when(fB drawNetPath(cv netGnd "Metal1" 0.30 list(fB car(fB):yGnd)))
        when(fG connectGateToM2(cv tf netClk fG (3.5 * xPitch)+2.2 yClkBot))

        ; --- 5. Exact Netlist Mapping: (col topNM midNM botNM) ---
        ; Matches Spectre netlist for op0..op7 (gates: i2/i2b, i1/i1b, i0/i0b)
        colMap = list(
            list(0 "NM5"  "NM4"  "NM6")   ; op0: i2,  i1,  i0
            list(1 "NM9"  "NM8"  "NM7")   ; op1: i2,  i1,  i0b
            list(2 "NM10" "NM15" "NM20")  ; op2: i2,  i1b, i0
            list(3 "NM11" "NM16" "NM21")  ; op3: i2,  i1b, i0b
            list(4 "NM12" "NM17" "NM23")  ; op4: i2b, i1,  i0
            list(5 "NM13" "NM18" "NM22")  ; op5: i2b, i1,  i0b
            list(6 "NM14" "NM19" "NM24")  ; op6: i2b, i1b, i0
            list(7 "NM3"  "NM2"  "NM25")  ; op7: i2b, i1b, i0b
        )

        ; --- 6. Place 8 Columns (PM0..PM7, Parallel Pull-Down NMOS) ---
        foreach(colCfg colMap
            col       = nth(0 colCfg)
            nmTopName = nth(1 colCfg)
            nmMidName = nth(2 colCfg)
            nmBotName = nth(3 colCfg)

            x    = col * xPitch
            xTap = x - 1.5
            xVia = x + 2.2

            ; Instantiate devices with Detached body ties
            pmInst = placeMosAuto(cv pdkLib "pmos" sprintf(nil "PM%d" col) x yPmos  "R0" pmosW lUm t)
            nmTop  = placeMosAuto(cv pdkLib "nmos" nmTopName               x yNmTop "R0" nmosW lUm nil)
            nmMid  = placeMosAuto(cv pdkLib "nmos" nmMidName               x yNmMid "R0" nmosW lUm nil)
            nmBot  = placeMosAuto(cv pdkLib "nmos" nmBotName               x yNmBot "R0" nmosW lUm nil)

            ; Query grid-snapped terminal centers
            pD    = getPinCenter(pmInst "D")  pS    = getPinCenter(pmInst "S")
            pG    = getPinCenter(pmInst "G")  pB    = getPinCenter(pmInst "B")
            nTopD = getPinCenter(nmTop  "D")  nTopS = getPinCenter(nmTop  "S")
            nTopG = getPinCenter(nmTop  "G")  nTopB = getPinCenter(nmTop  "B")
            nMidD = getPinCenter(nmMid  "D")  nMidS = getPinCenter(nmMid  "S")
            nMidG = getPinCenter(nmMid  "G")  nMidB = getPinCenter(nmMid  "B")
            nBotD = getPinCenter(nmBot  "D")  nBotS = getPinCenter(nmBot  "S")
            nBotG = getPinCenter(nmBot  "G")  nBotB = getPinCenter(nmBot  "B")

            ; --- Body Connections (pure Metal1 to detached B terminals) ---
            placeViaOnNet(cv tf netVdd "M1_NWELL" (x+0.5):yVdd)
            when(pB drawNetPath(cv netVdd "Metal1" 0.30 list(pB car(pB):yVdd)))

            drawNetPath(cv netGnd "Metal1" 0.32 list(xTap:yGnd xTap:yNmTop+0.4))
            when(nTopB drawNetPath(cv netGnd "Metal1" 0.30 list(nTopB xTap:cadr(nTopB))))
            when(nMidB drawNetPath(cv netGnd "Metal1" 0.30 list(nMidB xTap:cadr(nMidB))))
            when(nBotB drawNetPath(cv netGnd "Metal1" 0.30 list(nBotB xTap:cadr(nBotB))))

            ; --- NOR Decoder Bus Selection (inverted vs NAND) ---
            if(col < 4 then
                yBusTop = yI2   netBusTop = netI2
            else
                yBusTop = yI2b  netBusTop = netI2b
            )
            if(mod(col/2 2) == 0 then
                yBusMid = yI1   netBusMid = netI1
            else
                yBusMid = yI1b  netBusMid = netI1b
            )
            if(mod(col 2) == 0 then
                yBusBot = yI0   netBusBot = netI0
            else
                yBusBot = yI0b  netBusBot = netI0b
            )

            ; --- Stacked Gate-to-Metal2 Connections ---
            when(pG    connectGateToM2(cv tf netClk    pG    xVia yClkTop))
            when(nTopG connectGateToM2(cv tf netBusTop nTopG xVia yBusTop))
            when(nMidG connectGateToM2(cv tf netBusMid nMidG xVia yBusMid))
            when(nBotG connectGateToM2(cv tf netBusBot nBotG xVia yBusBot))

            ; --- PMOS Source -> vdd! ---
            when(pS drawNetPath(cv netVdd "Metal1" 0.30 list(pS car(pS):yVdd)))

            ; --- Parallel Drains -> op0..op7 (single vertical Metal1 spine) ---
            when(pD && nTopD && nMidD && nBotD
                netOp = createPinAndLabel(cv sprintf(nil "op%d" col) "Metal1" car(pD) yPmos-0.8)
                drawNetPath(cv netOp "Metal1" 0.30 list(nBotD nMidD nTopD car(pD):cadr(nTopD) pD))
            )

            ; --- Parallel Sources -> net1 (single vertical Metal1 spine + M2_M1 via) ---
            when(nTopS && nMidS && nBotS
                drawNetPath(cv netNet1 "Metal1" 0.30 list(nTopS nMidS nBotS car(nBotS):yNet1))
                placeViaOnNet(cv tf netNet1 "M2_M1" car(nBotS):yNet1)
            )
        )

        dbSave(cv)
        printf("\n>>> Layout generated for %s / %s <<<\n" libName cellName)
    )
)