    .text
    .balign 2
    .global unit_tests
unit_tests:


    .type case_add_register, @function
case_add_register:              add      r2, r5
    .type case_add_immediate, @function
case_add_immediate:             add      #7, r5
    .type case_addn_register, @function
case_addn_register:             addn     r2, r5
    .type case_addn_immediate, @function
case_addn_immediate:            addn     #7, r5
    .type case_cmp_register, @function
case_cmp_register:              cmp      r2, r5
    .type case_cmp_immediate, @function
case_cmp_immediate:             cmp      #7, r5
    .type case_add2, @function
case_add2:                      add2     #-3, r5
    .type case_addn2, @function
case_addn2:                     addn2    #-3, r5
    .type case_cmp2, @function
case_cmp2:                      cmp2     #-3, r5
    .type case_addc, @function
case_addc:                      addc     r2, r5
    .type case_sub, @function
case_sub:                       sub      r2, r5
    .type case_subc, @function
case_subc:                      subc     r2, r5
    .type case_subn, @function
case_subn:                      subn     r2, r5
    .type case_addsp, @function
case_addsp:                     addsp    #-20


    .type case_and_register, @function
case_and_register:              and      r2, r5
    .type case_and_memory, @function
case_and_memory:                and      r2, @r5
    .type case_andh, @function
case_andh:                      andh     r2, @r5
    .type case_andb, @function
case_andb:                      andb     r2, @r5
    .type case_or_register, @function
case_or_register:               or       r2, r5
    .type case_or_memory, @function
case_or_memory:                 or       r2, @r5
    .type case_orh, @function
case_orh:                       orh      r2, @r5
    .type case_orb, @function
case_orb:                       orb      r2, @r5
    .type case_eor_register, @function
case_eor_register:              eor      r2, r5
    .type case_eor_memory, @function
case_eor_memory:                eor      r2, @r5
    .type case_eorh, @function
case_eorh:                      eorh     r2, @r5
    .type case_eorb, @function
case_eorb:                      eorb     r2, @r5
    .type case_bandl, @function
case_bandl:                     bandl    #5, @r3
    .type case_bandh, @function
case_bandh:                     bandh    #5, @r3
    .type case_borl, @function
case_borl:                      borl     #5, @r3
    .type case_borh, @function
case_borh:                      borh     #5, @r3
    .type case_beorl, @function
case_beorl:                     beorl    #5, @r3
    .type case_beorh, @function
case_beorh:                     beorh    #5, @r3
    .type case_btstl, @function
case_btstl:                     btstl    #5, @r3
    .type case_btsth, @function
case_btsth:                     btsth    #5, @r3
    .type case_andccr, @function
case_andccr:                    andccr   #0x53
    .type case_orccr, @function
case_orccr:                     orccr    #0x53


    .type case_mul, @function
case_mul:                       mul      r2, r5
    .type case_mulu, @function
case_mulu:                      mulu     r2, r5
    .type case_mulh, @function
case_mulh:                      mulh     r2, r5
    .type case_muluh, @function
case_muluh:                     muluh    r2, r5
    .type case_div0s, @function
case_div0s:                     div0s    r5
    .type case_div0u, @function
case_div0u:                     div0u    r5
    .type case_div1, @function
case_div1:                      div1     r5
    .type case_div2, @function
case_div2:                      div2     r5
    .type case_div3, @function
case_div3:                      div3
    .type case_div4s, @function
case_div4s:                     div4s
    .type case_lsl_register, @function
case_lsl_register:              lsl      r2, r5
    .type case_lsl_immediate, @function
case_lsl_immediate:             lsl      #7, r5
    .type case_lsl2, @function
case_lsl2:                      lsl2     #3, r5
    .type case_lsr_register, @function
case_lsr_register:              lsr      r2, r5
    .type case_lsr_immediate, @function
case_lsr_immediate:             lsr      #7, r5
    .type case_lsr2, @function
case_lsr2:                      lsr2     #3, r5
    .type case_asr_register, @function
case_asr_register:              asr      r2, r5
    .type case_asr_immediate, @function
case_asr_immediate:             asr      #7, r5
    .type case_asr2, @function
case_asr2:                      asr2     #3, r5
    .type case_extsb, @function
case_extsb:                     extsb    r5
    .type case_extub, @function
case_extub:                     extub    r5
    .type case_extsh, @function
case_extsh:                     extsh    r5
    .type case_extuh, @function
case_extuh:                     extuh    r5


    .type case_ldi_8, @function
case_ldi_8:                     ldi:8    #0xa5, r5
    .type case_ldi_20, @function
case_ldi_20:                    ldi:20   #0xabcde, r5
    .type case_ldi_32, @function
case_ldi_32:                    ldi:32   #0x12345678, r5
    .type case_ld_indirect, @function
case_ld_indirect:               ld       @r2, r5
    .type case_ld_indexed, @function
case_ld_indexed:                ld       @(r13, r2), r5
    .type case_ld_frame, @function
case_ld_frame:                  ld       @(r14, -12), r5
    .type case_ld_stack, @function
case_ld_stack:                  ld       @(r15, 20), r5
    .type case_lduh_indirect, @function
case_lduh_indirect:             lduh     @r2, r5
    .type case_lduh_indexed, @function
case_lduh_indexed:              lduh     @(r13, r2), r5
    .type case_lduh_frame, @function
case_lduh_frame:                lduh     @(r14, -12), r5
    .type case_ldub_indirect, @function
case_ldub_indirect:             ldub     @r2, r5
    .type case_ldub_indexed, @function
case_ldub_indexed:              ldub     @(r13, r2), r5
    .type case_ldub_frame, @function
case_ldub_frame:                ldub     @(r14, -12), r5
    .type case_st_indirect, @function
case_st_indirect:               st       r5, @r2
    .type case_st_indexed, @function
case_st_indexed:                st       r5, @(r13, r2)
    .type case_st_frame, @function
case_st_frame:                  st       r5, @(r14, -12)
    .type case_st_stack, @function
case_st_stack:                  st       r5, @(r15, 20)
    .type case_sth_indirect, @function
case_sth_indirect:              sth      r5, @r2
    .type case_sth_indexed, @function
case_sth_indexed:               sth      r5, @(r13, r2)
    .type case_sth_frame, @function
case_sth_frame:                 sth      r5, @(r14, -12)
    .type case_stb_indirect, @function
case_stb_indirect:              stb      r5, @r2
    .type case_stb_indexed, @function
case_stb_indexed:               stb      r5, @(r13, r2)
    .type case_stb_frame, @function
case_stb_frame:                 stb      r5, @(r14, -12)
    .type case_ld_pop_general, @function
case_ld_pop_general:            ld       @r15+, r5
    .type case_st_push_general, @function
case_st_push_general:           st       r5, @-r15
    .type case_ld_pop_dedicated, @function
case_ld_pop_dedicated:          ld       @r15+, rp
    .type case_st_push_dedicated, @function
case_st_push_dedicated:         st       rp, @-r15
    .type case_ld_pop_ps, @function
case_ld_pop_ps:                 ld       @r15+, ps
    .type case_st_push_ps, @function
case_st_push_ps:                st       ps, @-r15
    .type case_ldm0, @function
case_ldm0:                      ldm0     (r0,r3,r6)
    .type case_ldm1, @function
case_ldm1:                      ldm1     (r8,r11,r14)
    .type case_stm0, @function
case_stm0:                      stm0     (r0,r3,r6)
    .type case_stm1, @function
case_stm1:                      stm1     (r8,r11,r14)
    .type case_xchb, @function
case_xchb:                      xchb     @r2, r5


    .type case_mov_general, @function
case_mov_general:               mov      r2, r5
    .type case_mov_from_dedicated, @function
case_mov_from_dedicated:        mov      mdl, r5
    .type case_mov_to_dedicated, @function
case_mov_to_dedicated:          mov      r5, mdl
    .type case_mov_from_ps, @function
case_mov_from_ps:               mov      ps, r5
    .type case_mov_to_ps, @function
case_mov_to_ps:                 mov      r5, ps
    .type case_dmov_load_ac, @function
case_dmov_load_ac:              dmov     @0x34, r13
    .type case_dmov_store_ac, @function
case_dmov_store_ac:             dmov     r13, @0x34
    .type case_dmov_to_ac_postinc, @function
case_dmov_to_ac_postinc:        dmov     @0x34, @r13+
    .type case_dmov_from_ac_postinc, @function
case_dmov_from_ac_postinc:      dmov     @r13+, @0x34
    .type case_dmovh_load_ac, @function
case_dmovh_load_ac:             dmovh    @0x34, r13
    .type case_dmovh_store_ac, @function
case_dmovh_store_ac:            dmovh    r13, @0x34
    .type case_dmovh_to_ac_postinc, @function
case_dmovh_to_ac_postinc:       dmovh    @0x34, @r13+
    .type case_dmovh_from_ac_postinc, @function
case_dmovh_from_ac_postinc:     dmovh    @r13+, @0x34
    .type case_dmovb_load_ac, @function
case_dmovb_load_ac:             dmovb    @0x34, r13
    .type case_dmovb_store_ac, @function
case_dmovb_store_ac:            dmovb    r13, @0x34
    .type case_dmovb_to_ac_postinc, @function
case_dmovb_to_ac_postinc:       dmovb    @0x34, @r13+
    .type case_dmovb_from_ac_postinc, @function
case_dmovb_from_ac_postinc:     dmovb    @r13+, @0x34
    .type case_dmov_push, @function
case_dmov_push:                 dmov     @0x34, @-r15
    .type case_dmov_pop, @function
case_dmov_pop:                  dmov     @r15+, @0x34


    .type case_bra, @function
case_bra:                       bra      .Ltarget
    .type case_bra_d, @function
case_bra_d:                     bra:d    .Ltarget
                                nop
    .type case_bno, @function
case_bno:                       bno      .Ltarget
    .type case_bno_d, @function
case_bno_d:                     bno:d    .Ltarget
                                nop
    .type case_beq, @function
case_beq:                       beq      .Ltarget
    .type case_beq_d, @function
case_beq_d:                     beq:d    .Ltarget
                                nop
    .type case_bne, @function
case_bne:                       bne      .Ltarget
    .type case_bne_d, @function
case_bne_d:                     bne:d    .Ltarget
                                nop
    .type case_bc, @function
case_bc:                        bc       .Ltarget
    .type case_bc_d, @function
case_bc_d:                      bc:d     .Ltarget
                                nop
    .type case_bnc, @function
case_bnc:                       bnc      .Ltarget
    .type case_bnc_d, @function
case_bnc_d:                     bnc:d    .Ltarget
                                nop
    .type case_bn, @function
case_bn:                        bn       .Ltarget
    .type case_bn_d, @function
case_bn_d:                      bn:d     .Ltarget
                                nop
    .type case_bp, @function
case_bp:                        bp       .Ltarget
    .type case_bp_d, @function
case_bp_d:                      bp:d     .Ltarget
                                nop
    .type case_bv, @function
case_bv:                        bv       .Ltarget
    .type case_bv_d, @function
case_bv_d:                      bv:d     .Ltarget
                                nop
    .type case_bnv, @function
case_bnv:                       bnv      .Ltarget
    .type case_bnv_d, @function
case_bnv_d:                     bnv:d    .Ltarget
                                nop
    .type case_blt, @function
case_blt:                       blt      .Ltarget
    .type case_blt_d, @function
case_blt_d:                     blt:d    .Ltarget
                                nop
    .type case_bge, @function
case_bge:                       bge      .Ltarget
    .type case_bge_d, @function
case_bge_d:                     bge:d    .Ltarget
                                nop
    .type case_ble, @function
case_ble:                       ble      .Ltarget
    .type case_ble_d, @function
case_ble_d:                     ble:d    .Ltarget
                                nop
    .type case_bgt, @function
case_bgt:                       bgt      .Ltarget
    .type case_bgt_d, @function
case_bgt_d:                     bgt:d    .Ltarget
                                nop
    .type case_bls, @function
case_bls:                       bls      .Ltarget
    .type case_bls_d, @function
case_bls_d:                     bls:d    .Ltarget
                                nop
    .type case_bhi, @function
case_bhi:                       bhi      .Ltarget
    .type case_bhi_d, @function
case_bhi_d:                     bhi:d    .Ltarget
                                nop
.Ltarget:
    .type case_jmp, @function
case_jmp:                       jmp      @r5
    .type case_call_relative, @function
case_call_relative:             call     .Ltarget
    .type case_call_indirect, @function
case_call_indirect:             call     @r5
    .type case_ret, @function
case_ret:                       ret
    .type case_jmp_d, @function
case_jmp_d:                     jmp:d    @r5
                                nop
    .type case_call_d_relative, @function
case_call_d_relative:           call:d   .Ltarget
                                nop
    .type case_call_d_indirect, @function
case_call_d_indirect:           call:d   @r5
                                nop
    .type case_ret_d, @function
case_ret_d:                     ret:d
                                nop


    .type case_int, @function
case_int:                       int      #0x35
    .type case_inte, @function
case_inte:                      inte
    .type case_reti, @function
case_reti:                      reti
    .type case_stilm, @function
case_stilm:                     stilm    #7
    .type case_enter, @function
case_enter:                     enter    #20
    .type case_leave, @function
case_leave:                     leave
    .type case_ldres, @function
case_ldres:                     ldres    @r5+, #3
    .type case_stres, @function
case_stres:                     stres    #3, @r5+
    .type case_copop, @function
case_copop:                     copop    #3, #0x5a, cr2, cr5
    .type case_copld, @function
case_copld:                     copld    #3, #0x5a, r2, cr5
    .type case_copst, @function
case_copst:                     copst    #3, #0x5a, cr2, r5
    .type case_copsv, @function
case_copsv:                     copsv    #3, #0x5a, cr2, r5
    .type case_nop, @function
case_nop:                       nop
