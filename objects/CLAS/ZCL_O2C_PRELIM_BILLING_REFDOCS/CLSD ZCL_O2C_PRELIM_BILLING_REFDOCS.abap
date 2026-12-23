class-pool .
*"* class pool for class ZCL_O2C_PRELIM_BILLING_REFDOCS

*"* local type definitions
include ZCL_O2C_PRELIM_BILLING_REFDOCSccdef.

*"* class ZCL_O2C_PRELIM_BILLING_REFDOCS definition
*"* public declarations
  include ZCL_O2C_PRELIM_BILLING_REFDOCScu.
*"* protected declarations
  include ZCL_O2C_PRELIM_BILLING_REFDOCSco.
*"* private declarations
  include ZCL_O2C_PRELIM_BILLING_REFDOCSci.
endclass. "ZCL_O2C_PRELIM_BILLING_REFDOCS definition

*"* macro definitions
include ZCL_O2C_PRELIM_BILLING_REFDOCSccmac.
*"* local class implementation
include ZCL_O2C_PRELIM_BILLING_REFDOCSccimp.

*"* test class
include ZCL_O2C_PRELIM_BILLING_REFDOCSccau.

class ZCL_O2C_PRELIM_BILLING_REFDOCS implementation.
*"* method's implementations
  include methods.
endclass. "ZCL_O2C_PRELIM_BILLING_REFDOCS implementation
